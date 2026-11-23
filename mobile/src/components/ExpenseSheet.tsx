import React, { useState, useEffect, useRef } from 'react'
import { Expense } from '../modules/stats'
import { parsePaise, paiseToInputString } from '../modules/money'
import { CATEGORIES, guessCategory, CATEGORY_PALETTE } from '../modules/categorize'

interface ExpenseSheetProps {
  isOpen: boolean
  initialExpense?: Expense | null
  learnedCategories: Record<string, string>
  onClose: () => void
  onSave: (
    data: {
      amountPaise: number
      note: string
      category: string
      date: string
      method: 'upi' | 'cash'
    },
    saveAndAddAnother?: boolean
  ) => Promise<void>
}

export const ExpenseSheet: React.FC<ExpenseSheetProps> = ({
  isOpen,
  initialExpense,
  learnedCategories,
  onClose,
  onSave,
}) => {
  const getTodayStr = () => new Date().toISOString().slice(0, 10)
  const getYesterdayStr = () => {
    const d = new Date()
    d.setDate(d.getDate() - 1)
    return d.toISOString().slice(0, 10)
  }

  const [amountInput, setAmountInput] = useState('')
  const [note, setNote] = useState('')
  const [selectedCategory, setSelectedCategory] = useState<string>('Other')
  const [isCategoryManuallyChosen, setIsCategoryManuallyChosen] = useState(false)
  const [date, setDate] = useState(getTodayStr())
  const [method, setMethod] = useState<'upi' | 'cash'>('upi')
  const [errorMessage, setErrorMessage] = useState<string | null>(null)
  const [isSubmitting, setIsSubmitting] = useState(false)

  const amountRef = useRef<HTMLInputElement>(null)

  // Initialize or reset form when modal opens or initialExpense changes
  useEffect(() => {
    if (!isOpen) return

    if (initialExpense) {
      setAmountInput(paiseToInputString(initialExpense.amountPaise))
      setNote(initialExpense.note || '')
      setSelectedCategory(initialExpense.category || 'Other')
      setIsCategoryManuallyChosen(true)
      setDate(initialExpense.date || getTodayStr())
      setMethod(initialExpense.method || 'upi')
    } else {
      setAmountInput('')
      setNote('')
      setSelectedCategory('Other')
      setIsCategoryManuallyChosen(false)
      setDate(getTodayStr())
      setMethod('upi')
    }
    setErrorMessage(null)

    // Focus amount input when opened
    setTimeout(() => {
      amountRef.current?.focus()
    }, 50)
  }, [isOpen, initialExpense])

  // Auto-guess category as user types note unless user manually chose a category
  const handleNoteChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const val = e.target.value
    setNote(val)
    if (!isCategoryManuallyChosen) {
      const guessed = guessCategory(val, learnedCategories)
      setSelectedCategory(guessed)
    }
  }

  const handleCategorySelect = (cat: string) => {
    setSelectedCategory(cat)
    setIsCategoryManuallyChosen(true)
  }

  const validateAndSave = async (addAnother: boolean = false) => {
    setErrorMessage(null)
    const amountPaise = parsePaise(amountInput)

    if (amountPaise <= 0) {
      setErrorMessage('Please enter an amount greater than 0')
      amountRef.current?.focus()
      return
    }

    if (!date) {
      setErrorMessage('Please select a valid date')
      return
    }

    setIsSubmitting(true)
    try {
      await onSave(
        {
          amountPaise,
          note: note.trim(),
          category: selectedCategory,
          date,
          method,
        },
        addAnother
      )

      if (addAnother) {
        // Reset amount and note for next entry, keep date, method, and category
        setAmountInput('')
        setNote('')
        setErrorMessage(null)
        setIsCategoryManuallyChosen(false)
        setTimeout(() => {
          amountRef.current?.focus()
        }, 50)
      } else {
        onClose()
      }
    } catch (err: unknown) {
      if (err instanceof Error) {
        setErrorMessage(err.message)
      } else {
        setErrorMessage('Failed to save expense')
      }
    } finally {
      setIsSubmitting(false)
    }
  }

  if (!isOpen) return null

  return (
    <div
      className="fixed inset-0 z-40 flex items-end justify-center bg-black/70"
      onClick={onClose}
      role="dialog"
      aria-modal="true"
    >
      <div
        className="sheet-in w-full max-w-md max-h-[92dvh] overflow-y-auto rounded-t-[28px] bg-[#151617] border-t border-[#27282b] px-5 pt-3 pb-8 text-[#ededec]"
        onClick={(e) => e.stopPropagation()}
      >
        {/* Grab bar */}
        <div className="w-12 h-1.5 rounded-full bg-[#27282b] mx-auto mb-4" />

        <div className="flex items-center justify-between mb-4">
          <h2 className="text-lg font-semibold tracking-tight">
            {initialExpense ? 'Edit expense' : 'New expense'}
          </h2>
          <button
            type="button"
            onClick={onClose}
            aria-label="Close"
            className="w-11 h-11 min-h-[44px] min-w-[44px] flex items-center justify-center text-[#a1a1a6] hover:text-[#ededec] rounded-full focus-visible:outline-2 focus-visible:outline-[#c8f542]"
          >
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
              <path d="M18 6L6 18M6 6l12 12" />
            </svg>
          </button>
        </div>

        {errorMessage && (
          <div className="mb-4 p-3 rounded-xl bg-[#ff7a6b]/15 border border-[#ff7a6b]/30 text-[#ff7a6b] text-sm">
            {errorMessage}
          </div>
        )}

        <form
          onSubmit={(e) => {
            e.preventDefault()
            validateAndSave(false)
          }}
          className="space-y-4"
        >
          {/* 1. Amount First and Focused */}
          <div>
            <label htmlFor="exp-amount" className="label block mb-1.5">
              Amount (₹) *
            </label>
            <div className="relative flex items-center">
              <span className="absolute left-4 text-lg font-semibold text-[#a1a1a6]">₹</span>
              <input
                id="exp-amount"
                ref={amountRef}
                type="text"
                inputMode="decimal"
                placeholder="0.00"
                value={amountInput}
                onChange={(e) => setAmountInput(e.target.value)}
                className="field pl-9 text-xl font-semibold"
                required
              />
            </div>
          </div>

          {/* 2. Note / Title (Optional) */}
          <div>
            <label htmlFor="exp-note" className="label block mb-1.5">
              What was it for? (optional)
            </label>
            <input
              id="exp-note"
              type="text"
              placeholder="e.g. Swiggy dinner, Uber to office"
              value={note}
              onChange={handleNoteChange}
              className="field"
            />
          </div>

          {/* 3. Category Chips */}
          <div>
            <div className="flex items-center justify-between mb-1.5">
              <label className="label">Category</label>
              {!isCategoryManuallyChosen && note.trim() && (
                <span className="text-xs text-[#c8f542]">Auto-guessed</span>
              )}
            </div>
            <div className="flex flex-wrap gap-2 max-h-36 overflow-y-auto p-1 rounded-xl bg-[#18191b] border border-[#27282b]">
              {CATEGORIES.map((cat) => {
                const isSelected = selectedCategory === cat
                const color = CATEGORY_PALETTE[cat]
                return (
                  <button
                    key={cat}
                    type="button"
                    onClick={() => handleCategorySelect(cat)}
                    className={`min-h-[44px] px-3.5 py-2 rounded-xl text-xs font-medium flex items-center gap-1.5 transition-colors focus-visible:outline-2 focus-visible:outline-[#c8f542] ${
                      isSelected
                        ? 'bg-[#ededec] text-[#0d0e0f] font-semibold'
                        : 'bg-[#151617] text-[#ededec] border border-[#27282b] hover:border-[#a1a1a6]'
                    }`}
                  >
                    <i
                      className="w-2.5 h-2.5 rounded-full"
                      style={{ backgroundColor: color }}
                    />
                    <span>{cat}</span>
                  </button>
                )
              })}
            </div>
          </div>

          {/* 4. Date with Today and Yesterday buttons */}
          <div>
            <label htmlFor="exp-date" className="label block mb-1.5">
              Date
            </label>
            <div className="flex gap-2">
              <input
                id="exp-date"
                type="date"
                value={date}
                onChange={(e) => setDate(e.target.value)}
                className="field flex-1"
                required
              />
              <button
                type="button"
                onClick={() => setDate(getTodayStr())}
                className={`min-h-[44px] px-3 rounded-xl text-xs font-medium border focus-visible:outline-2 focus-visible:outline-[#c8f542] ${
                  date === getTodayStr()
                    ? 'bg-[#27282b] text-[#ededec] border-[#a1a1a6]'
                    : 'bg-[#18191b] text-[#a1a1a6] border-[#27282b]'
                }`}
              >
                Today
              </button>
              <button
                type="button"
                onClick={() => setDate(getYesterdayStr())}
                className={`min-h-[44px] px-3 rounded-xl text-xs font-medium border focus-visible:outline-2 focus-visible:outline-[#c8f542] ${
                  date === getYesterdayStr()
                    ? 'bg-[#27282b] text-[#ededec] border-[#a1a1a6]'
                    : 'bg-[#18191b] text-[#a1a1a6] border-[#27282b]'
                }`}
              >
                Yesterday
              </button>
            </div>
          </div>

          {/* 5. Payment Method Toggle */}
          <div>
            <label className="label block mb-1.5">Payment Method</label>
            <div className="flex rounded-xl bg-[#18191b] p-1 border border-[#27282b]">
              <button
                type="button"
                onClick={() => setMethod('upi')}
                className={`flex-1 min-h-[44px] rounded-lg text-xs font-medium transition-colors focus-visible:outline-2 focus-visible:outline-[#c8f542] ${
                  method === 'upi' ? 'bg-[#27282b] text-[#ededec] font-semibold' : 'text-[#a1a1a6]'
                }`}
              >
                UPI
              </button>
              <button
                type="button"
                onClick={() => setMethod('cash')}
                className={`flex-1 min-h-[44px] rounded-lg text-xs font-medium transition-colors focus-visible:outline-2 focus-visible:outline-[#c8f542] ${
                  method === 'cash' ? 'bg-[#27282b] text-[#ededec] font-semibold' : 'text-[#a1a1a6]'
                }`}
              >
                Cash
              </button>
            </div>
          </div>

          {/* Action Buttons */}
          <div className="pt-2 flex flex-col gap-2">
            <button
              type="submit"
              disabled={isSubmitting}
              className="btn w-full text-sm font-semibold"
            >
              {isSubmitting ? 'Saving...' : initialExpense ? 'Update expense' : 'Save expense'}
            </button>

            {!initialExpense && (
              <button
                type="button"
                disabled={isSubmitting}
                onClick={() => validateAndSave(true)}
                className="w-full min-h-[44px] py-2.5 rounded-full bg-[#18191b] border border-[#27282b] text-sm font-medium text-[#ededec] hover:border-[#a1a1a6] focus-visible:outline-2 focus-visible:outline-[#c8f542]"
              >
                Save and add another
              </button>
            )}
          </div>
        </form>
      </div>
    </div>
  )
}
