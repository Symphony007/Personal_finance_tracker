import React, { useState, useEffect } from "react";
import {
  Category,
  PaymentMethod,
  Transaction,
  TransactionInput,
  TransactionType,
  parseRupeesToPaise,
  paiseToInputString,
} from "../api";

interface TransactionFormModalProps {
  isOpen: boolean;
  onClose: () => void;
  onSave: (data: TransactionInput, id?: string) => Promise<void>;
  categories: Category[];
  initialData?: Transaction | null;
  onOpenCategoryManager: () => void;
}

export const TransactionFormModal: React.FC<TransactionFormModalProps> = ({
  isOpen,
  onClose,
  onSave,
  categories,
  initialData,
  onOpenCategoryManager,
}) => {
  const getTodayDate = () => {
    const today = new Date();
    const y = today.getFullYear();
    const m = (today.getMonth() + 1).toString().padStart(2, "0");
    const d = today.getDate().toString().padStart(2, "0");
    return `${y}-${m}-${d}`;
  };

  const [type, setType] = useState<TransactionType>("expense");
  const [amountStr, setAmountStr] = useState<string>("");
  const [categoryId, setCategoryId] = useState<string>("");
  const [date, setDate] = useState<string>(getTodayDate());
  const [paymentMethod, setPaymentMethod] = useState<PaymentMethod>("UPI");
  const [note, setNote] = useState<string>("");
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [isSubmitting, setIsSubmitting] = useState<boolean>(false);

  // Sync state when modal opens or initialData changes
  useEffect(() => {
    if (initialData) {
      setType(initialData.type);
      setAmountStr(paiseToInputString(initialData.amount));
      setCategoryId(initialData.category_id);
      setDate(initialData.date);
      setPaymentMethod(initialData.payment_method);
      setNote(initialData.note || "");
    } else {
      setType("expense");
      setAmountStr("");
      setDate(getTodayDate());
      setPaymentMethod("UPI");
      setNote("");
      // Pick first matching category if available
      const matching = categories.filter((c) => c.type === "expense");
      setCategoryId(matching.length > 0 ? matching[0].id : "");
    }
    setErrorMessage(null);
  }, [initialData, isOpen, categories]);

  // When type changes and current category doesn't match new type, switch to first available
  const handleTypeChange = (newType: TransactionType) => {
    setType(newType);
    const matching = categories.filter((c) => c.type === newType);
    const currentStillValid = matching.some((c) => c.id === categoryId);
    if (!currentStillValid) {
      setCategoryId(matching.length > 0 ? matching[0].id : "");
    }
  };

  if (!isOpen) return null;

  const filteredCategories = categories.filter((c) => c.type === type);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setErrorMessage(null);

    // Validate amount
    const paise = parseRupeesToPaise(amountStr);
    if (paise <= 0) {
      setErrorMessage("Please enter an amount greater than 0");
      return;
    }

    // Validate category
    if (!categoryId) {
      setErrorMessage("Please select a category");
      return;
    }

    // Validate date
    if (!date) {
      setErrorMessage("Please select a valid date");
      return;
    }

    setIsSubmitting(true);
    try {
      await onSave(
        {
          amount: paise,
          type,
          category_id: categoryId,
          date,
          payment_method: paymentMethod,
          note: note.trim(),
        },
        initialData?.id
      );
      onClose();
    } catch (err: unknown) {
      if (err instanceof Error) {
        setErrorMessage(err.message);
      } else {
        setErrorMessage("Failed to save transaction");
      }
    } finally {
      setIsSubmitting(false);
    }
  };

  return (
    <div className="modal-overlay" onClick={onClose} role="dialog" aria-modal="true">
      <div className="modal-card" onClick={(e) => e.stopPropagation()}>
        <div className="modal-header">
          <h2 className="modal-title">
            {initialData ? "Edit Transaction" : "Add Transaction"}
          </h2>
          <button
            type="button"
            className="btn btn-sm"
            onClick={onClose}
            aria-label="Close"
          >
            &times;
          </button>
        </div>

        {errorMessage && <div className="form-error">{errorMessage}</div>}

        <form onSubmit={handleSubmit}>
          {/* Type Toggle */}
          <div className="form-group">
            <label>Type</label>
            <div className="form-type-toggle">
              <button
                type="button"
                className={type === "expense" ? "active-expense" : ""}
                onClick={() => handleTypeChange("expense")}
              >
                Expense
              </button>
              <button
                type="button"
                className={type === "income" ? "active-income" : ""}
                onClick={() => handleTypeChange("income")}
              >
                Income
              </button>
            </div>
          </div>

          {/* Amount and Payment Method */}
          <div className="form-row">
            <div className="form-group">
              <label htmlFor="tx-amount">Amount (₹)</label>
              <input
                id="tx-amount"
                type="number"
                step="0.01"
                min="0.01"
                placeholder="0.00"
                value={amountStr}
                onChange={(e) => setAmountStr(e.target.value)}
                required
                autoFocus
              />
            </div>
            <div className="form-group">
              <label htmlFor="tx-method">Payment Method</label>
              <select
                id="tx-method"
                value={paymentMethod}
                onChange={(e) => setPaymentMethod(e.target.value as PaymentMethod)}
              >
                <option value="UPI">UPI</option>
                <option value="Cash">Cash</option>
              </select>
            </div>
          </div>

          {/* Category */}
          <div className="form-group">
            <div style={{ display: "flex", justifyContent: "space-between", alignItems: "baseline" }}>
              <label htmlFor="tx-category">Category</label>
              <button
                type="button"
                className="btn btn-sm"
                onClick={onOpenCategoryManager}
                style={{ border: "none", background: "none", color: "var(--color-primary)", padding: 0 }}
              >
                + Manage Categories
              </button>
            </div>
            <select
              id="tx-category"
              value={categoryId}
              onChange={(e) => setCategoryId(e.target.value)}
              required
            >
              <option value="" disabled>
                Select category...
              </option>
              {filteredCategories.map((cat) => (
                <option key={cat.id} value={cat.id}>
                  {cat.name}
                </option>
              ))}
            </select>
          </div>

          {/* Date */}
          <div className="form-group">
            <label htmlFor="tx-date">Date</label>
            <input
              id="tx-date"
              type="date"
              value={date}
              onChange={(e) => setDate(e.target.value)}
              required
            />
          </div>

          {/* Note */}
          <div className="form-group">
            <label htmlFor="tx-note">Note (optional)</label>
            <input
              id="tx-note"
              type="text"
              placeholder="e.g. Dinner, Grocery store"
              maxLength={200}
              value={note}
              onChange={(e) => setNote(e.target.value)}
            />
          </div>

          <div className="form-actions">
            <button
              type="button"
              className="btn"
              onClick={onClose}
              disabled={isSubmitting}
            >
              Cancel
            </button>
            <button
              type="submit"
              className="btn btn-primary"
              disabled={isSubmitting}
            >
              {isSubmitting ? "Saving..." : initialData ? "Update Transaction" : "Save Transaction"}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};
