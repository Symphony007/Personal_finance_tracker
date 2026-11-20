import React, { useState, useEffect, useRef } from 'react'
import type { Account, Category } from '../types'
import { getCategoryColor } from '../utils'
import { X, Check } from 'lucide-react'

interface QuickAddSheetProps {
  isOpen: boolean
  onClose: () => void
  onSave: (transactionData: {
    account_id: string
    amount_minor: number
    merchant_raw: string
    category_id: string | null
    ts: string
    direction: 'debit' | 'credit'
    source: string
  }) => Promise<void>
  categories: Category[]
  accounts: Account[]
}

export const QuickAddSheet: React.FC<QuickAddSheetProps> = ({
  isOpen,
  onClose,
  onSave,
  categories,
  accounts,
}) => {
  const [amountStr, setAmountStr] = useState('')
  const [merchant, setMerchant] = useState('')
  const [selectedCategoryId, setSelectedCategoryId] = useState<string | null>(null)
  const [paymentType, setPaymentType] = useState<'cash' | 'upi'>('cash')
  const [dateStr, setDateStr] = useState(() => new Date().toISOString().slice(0, 10))
  const [saving, setSaving] = useState(false)
  const [savedSuccess, setSavedSuccess] = useState(false)

  const amountInputRef = useRef<HTMLInputElement>(null)

  useEffect(() => {
    if (isOpen) {
      setAmountStr('')
      setMerchant('')
      setSavedSuccess(false)
      // Focus amount on open
      setTimeout(() => {
        amountInputRef.current?.focus()
      }, 50)
    }
  }, [isOpen])

  // Global ESC listener inside modal
  useEffect(() => {
    function handleKeyDown(e: KeyboardEvent) {
      if (!isOpen) return
      if (e.key === 'Escape') {
        onClose()
      }
    }
    window.addEventListener('keydown', handleKeyDown)
    return () => window.removeEventListener('keydown', handleKeyDown)
  }, [isOpen, onClose])

  if (!isOpen) return null

  // Find cash account and bank account
  const cashAccount = accounts.find((a) => a.type === 'cash') || accounts[0]
  const bankAccount = accounts.find((a) => a.type === 'bank') || accounts[0]

  // Filter top expense categories for quick chips
  const expenseCategories = categories.filter((c) => !c.is_income)

  const handleSubmit = async (e?: React.FormEvent) => {
    if (e) e.preventDefault()
    const cleanAmount = parseFloat(amountStr)
    if (isNaN(cleanAmount) || cleanAmount <= 0) {
      amountInputRef.current?.focus()
      return
    }

    const amountMinor = Math.round(cleanAmount * 100)
    const targetAccount = paymentType === 'cash' ? cashAccount : bankAccount
    const timestamp = `${dateStr}T${new Date().toTimeString().slice(0, 8)}Z`

    setSaving(true)
    try {
      await onSave({
        account_id: targetAccount.id,
        amount_minor: amountMinor,
        merchant_raw: merchant.trim() || (paymentType === 'cash' ? 'Cash Expense' : 'UPI Expense'),
        category_id: selectedCategoryId,
        ts: timestamp,
        direction: 'debit',
        source: 'manual',
      })

      setSavedSuccess(true)
      // Reset for quick consecutive entry
      setAmountStr('')
      setMerchant('')
      setTimeout(() => {
        setSavedSuccess(false)
        amountInputRef.current?.focus()
      }, 600)
    } finally {
      setSaving(false)
    }
  }

  const handleKeyDown = (e: React.KeyboardEvent) => {
    if (e.key === 'Enter' && !e.shiftKey) {
      e.preventDefault()
      handleSubmit()
    }
  }

  return (
    <div className="sheet-backdrop" onClick={onClose}>
      <div
        className="quick-add-sheet"
        onClick={(e) => e.stopPropagation()}
        role="dialog"
        aria-label="Add transaction"
      >
        <div className="sheet-header">
          <span className="sheet-title">New expense</span>
          <button onClick={onClose} className="sheet-close-btn" aria-label="Close">
            <X size={16} strokeWidth={1.5} />
          </button>
        </div>

        <form onSubmit={handleSubmit} onKeyDown={handleKeyDown}>
          {/* Amount: First and largest */}
          <div className="amount-input-group">
            <span className="currency-prefix">₹</span>
            <input
              ref={amountInputRef}
              type="number"
              step="any"
              placeholder="0"
              value={amountStr}
              onChange={(e) => setAmountStr(e.target.value)}
              className="large-amount-input tnum"
              required
            />
          </div>

          {/* Merchant / Description */}
          <div className="field-group">
            <label className="field-label" htmlFor="merchant-input">What was it for?</label>
            <input
              id="merchant-input"
              type="text"
              placeholder="e.g. Chai, Swiggy, Groceries"
              value={merchant}
              onChange={(e) => setMerchant(e.target.value)}
              className="text-input"
            />
          </div>

          {/* Category chips */}
          <div className="field-group">
            <span className="field-label">Category</span>
            <div className="category-chips-row">
              {expenseCategories.slice(0, 10).map((cat) => {
                const isSelected = selectedCategoryId === cat.id
                const dotColor = getCategoryColor(cat.id)
                return (
                  <button
                    type="button"
                    key={cat.id}
                    className={`category-chip ${isSelected ? 'active' : ''}`}
                    onClick={() => setSelectedCategoryId(isSelected ? null : cat.id)}
                  >
                    <span className="category-dot" style={{ backgroundColor: dotColor }} />
                    <span>{cat.name}</span>
                  </button>
                )
              })}
            </div>
          </div>

          {/* Payment Method & Date */}
          <div className="fields-row">
            <div className="field-col">
              <span className="field-label">Payment method</span>
              <div className="toggle-group">
                <button
                  type="button"
                  className={`toggle-option ${paymentType === 'cash' ? 'selected' : ''}`}
                  onClick={() => setPaymentType('cash')}
                >
                  Cash
                </button>
                <button
                  type="button"
                  className={`toggle-option ${paymentType === 'upi' ? 'selected' : ''}`}
                  onClick={() => setPaymentType('upi')}
                >
                  UPI / Bank
                </button>
              </div>
            </div>

            <div className="field-col">
              <label className="field-label" htmlFor="date-input">Date</label>
              <input
                id="date-input"
                type="date"
                value={dateStr}
                onChange={(e) => setDateStr(e.target.value)}
                className="date-input"
              />
            </div>
          </div>

          {/* Footer actions */}
          <div className="sheet-footer">
            <button
              type="submit"
              className={`submit-expense-btn ${savedSuccess ? 'success' : ''}`}
              disabled={saving}
            >
              {savedSuccess ? (
                <>
                  <Check size={16} /> Saved!
                </>
              ) : (
                'Add expense'
              )}
            </button>
            <span className="shortcut-hint">Press Enter to save, Esc to close</span>
          </div>
        </form>
      </div>
    </div>
  )
}
