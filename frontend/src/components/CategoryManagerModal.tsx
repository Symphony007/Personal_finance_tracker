import React, { useState } from "react";
import { Category, CategoryCreateInput, TransactionType } from "../api";

interface CategoryManagerModalProps {
  isOpen: boolean;
  onClose: () => void;
  categories: Category[];
  onAddCategory: (data: CategoryCreateInput) => Promise<void>;
  onDeleteCategory: (id: string) => Promise<void>;
}

const PALETTE_KEYS = [
  "cat-1",
  "cat-2",
  "cat-3",
  "cat-4",
  "cat-5",
  "cat-6",
  "cat-7",
  "cat-8",
  "cat-9",
  "cat-10",
];

export const CategoryManagerModal: React.FC<CategoryManagerModalProps> = ({
  isOpen,
  onClose,
  categories,
  onAddCategory,
  onDeleteCategory,
}) => {
  const [name, setName] = useState("");
  const [type, setType] = useState<TransactionType>("expense");
  const [colorKey, setColorKey] = useState("cat-1");
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [deletingId, setDeletingId] = useState<string | null>(null);

  if (!isOpen) return null;

  const handleAdd = async (e: React.FormEvent) => {
    e.preventDefault();
    setErrorMessage(null);

    const trimmed = name.trim();
    if (!trimmed) {
      setErrorMessage("Please enter a category name");
      return;
    }

    setIsSubmitting(true);
    try {
      await onAddCategory({
        name: trimmed,
        type,
        color_key: colorKey,
      });
      setName("");
      // Cycle to next color
      const nextIdx = (PALETTE_KEYS.indexOf(colorKey) + 1) % PALETTE_KEYS.length;
      setColorKey(PALETTE_KEYS[nextIdx]);
    } catch (err: unknown) {
      if (err instanceof Error) {
        setErrorMessage(err.message);
      } else {
        setErrorMessage("Failed to add category");
      }
    } finally {
      setIsSubmitting(false);
    }
  };

  const handleDelete = async (cat: Category) => {
    if (cat.transaction_count > 0) {
      setErrorMessage(
        `Cannot delete "${cat.name}": it is used by ${cat.transaction_count} transaction(s)`
      );
      return;
    }

    setErrorMessage(null);
    setDeletingId(cat.id);
    try {
      await onDeleteCategory(cat.id);
    } catch (err: unknown) {
      if (err instanceof Error) {
        setErrorMessage(err.message);
      } else {
        setErrorMessage("Failed to delete category");
      }
    } finally {
      setDeletingId(null);
    }
  };

  return (
    <div className="modal-overlay" onClick={onClose} role="dialog" aria-modal="true">
      <div className="modal-card" onClick={(e) => e.stopPropagation()}>
        <div className="modal-header">
          <h2 className="modal-title">Manage Categories</h2>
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

        <h3
          style={{
            fontSize: "var(--font-size-sm)",
            fontWeight: "var(--font-weight-semibold)",
            marginBottom: "var(--space-2)",
          }}
        >
          Existing Categories
        </h3>
        <div className="category-manager-list">
          {categories.map((cat) => (
            <div key={cat.id} className="category-manager-item">
              <div style={{ display: "flex", alignItems: "center", gap: "var(--space-2)" }}>
                <span
                  className={`category-swatch swatch-${cat.color_key}`}
                  aria-hidden="true"
                />
                <span style={{ fontWeight: "var(--font-weight-medium)" }}>{cat.name}</span>
                <span
                  style={{
                    fontSize: "var(--font-size-xs)",
                    color: "var(--color-text-muted)",
                    textTransform: "capitalize",
                  }}
                >
                  ({cat.type})
                </span>
                {cat.transaction_count > 0 && (
                  <span
                    style={{
                      fontSize: "var(--font-size-xs)",
                      color: "var(--color-text-muted)",
                    }}
                  >
                    • {cat.transaction_count} tx
                  </span>
                )}
              </div>

              <button
                type="button"
                className="btn btn-sm btn-danger"
                disabled={cat.transaction_count > 0 || deletingId === cat.id}
                title={
                  cat.transaction_count > 0
                    ? "Categories with transactions cannot be deleted"
                    : "Delete category"
                }
                onClick={() => handleDelete(cat)}
              >
                {deletingId === cat.id ? "..." : "Delete"}
              </button>
            </div>
          ))}
        </div>

        <h3
          style={{
            fontSize: "var(--font-size-sm)",
            fontWeight: "var(--font-weight-semibold)",
            marginBottom: "var(--space-2)",
          }}
        >
          Add New Category
        </h3>
        <form onSubmit={handleAdd}>
          <div className="form-row">
            <div className="form-group">
              <label htmlFor="new-cat-name">Category Name</label>
              <input
                id="new-cat-name"
                type="text"
                placeholder="e.g. Subscriptions"
                value={name}
                onChange={(e) => setName(e.target.value)}
                required
              />
            </div>

            <div className="form-group">
              <label htmlFor="new-cat-type">Type</label>
              <select
                id="new-cat-type"
                value={type}
                onChange={(e) => setType(e.target.value as TransactionType)}
              >
                <option value="expense">Expense</option>
                <option value="income">Income</option>
              </select>
            </div>
          </div>

          <div className="form-group">
            <label>Color Swatch</label>
            <div className="palette-picker">
              {PALETTE_KEYS.map((pk) => (
                <button
                  type="button"
                  key={pk}
                  className={`palette-option swatch-${pk} ${
                    colorKey === pk ? "selected" : ""
                  }`}
                  onClick={() => setColorKey(pk)}
                  aria-label={`Select color ${pk}`}
                />
              ))}
            </div>
          </div>

          <div className="form-actions" style={{ marginTop: "var(--space-4)" }}>
            <button
              type="submit"
              className="btn btn-primary"
              disabled={isSubmitting}
            >
              {isSubmitting ? "Adding..." : "+ Add Category"}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};
