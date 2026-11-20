import React, { useState, useEffect, useRef } from 'react'
import type { Category, Transaction } from '../types'
import { getCategoryColor } from '../utils'
import { Check, X } from 'lucide-react'

interface CategoryPopoverProps {
  transaction: Transaction
  categories: Category[]
  onSelectCategory: (categoryId: string | null, alwaysUse: boolean) => Promise<void>
  onClose: () => void
}

export const CategoryPopover: React.FC<CategoryPopoverProps> = ({
  transaction,
  categories,
  onSelectCategory,
  onClose,
}) => {
  const [alwaysUse, setAlwaysUse] = useState(false)
  const [loading, setLoading] = useState(false)
  const popoverRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    function handleClickOutside(event: MouseEvent) {
      if (popoverRef.current && !popoverRef.current.contains(event.target as Node)) {
        onClose()
      }
    }
    function handleKeyDown(event: KeyboardEvent) {
      if (event.key === 'Escape') {
        onClose()
      }
    }

    document.addEventListener('mousedown', handleClickOutside)
    document.addEventListener('keydown', handleKeyDown)
    return () => {
      document.removeEventListener('mousedown', handleClickOutside)
      document.removeEventListener('keydown', handleKeyDown)
    }
  }, [onClose])

  const handleChoose = async (catId: string | null) => {
    setLoading(true)
    try {
      await onSelectCategory(catId, alwaysUse)
      onClose()
    } finally {
      setLoading(false)
    }
  }

  // Filter only expense categories if this is a debit, or show all
  const expenseCategories = categories.filter((c) => !c.is_income)

  return (
    <div className="popover-backdrop">
      <div className="category-popover" ref={popoverRef} role="dialog" aria-label="Select category">
        <div className="popover-header">
          <span className="popover-title">Category for {transaction.merchant_norm || transaction.merchant_raw}</span>
          <button onClick={onClose} className="popover-close-btn" aria-label="Close">
            <X size={15} strokeWidth={1.5} />
          </button>
        </div>

        <div className="popover-list">
          <button
            key="none"
            className={`popover-cat-item ${transaction.category_id === null ? 'selected' : ''}`}
            onClick={() => handleChoose(null)}
            disabled={loading}
          >
            <span className="category-dot" style={{ backgroundColor: '#8E8E93' }} />
            <span className="cat-item-name">Uncategorized</span>
            {transaction.category_id === null && <Check size={14} className="check-icon" />}
          </button>

          {expenseCategories.map((cat) => {
            const isSelected = transaction.category_id === cat.id
            const dotColor = getCategoryColor(cat.id)
            return (
              <button
                key={cat.id}
                className={`popover-cat-item ${isSelected ? 'selected' : ''}`}
                onClick={() => handleChoose(cat.id)}
                disabled={loading}
              >
                <span className="category-dot" style={{ backgroundColor: dotColor }} />
                <span className="cat-item-name">{cat.name}</span>
                {isSelected && <Check size={14} className="check-icon" />}
              </button>
            )
          })}
        </div>

        <div className="popover-footer">
          <label className="always-checkbox-label">
            <input
              type="checkbox"
              checked={alwaysUse}
              onChange={(e) => setAlwaysUse(e.target.checked)}
              disabled={loading}
            />
            <span>Always use this for {transaction.merchant_norm || transaction.merchant_raw}</span>
          </label>
        </div>
      </div>
    </div>
  )
}
