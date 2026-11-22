import React, { useEffect, useState, useCallback } from "react";
import {
  Category,
  CategoryCreateInput,
  MonthSummary as MonthSummaryType,
  Transaction,
  TransactionInput,
  createCategory,
  createTransaction,
  deleteCategory,
  deleteTransaction,
  fetchCategories,
  fetchSummary,
  fetchTransactions,
  updateTransaction,
} from "./api";
import { MonthSwitcher } from "./components/MonthSwitcher";
import { MonthSummary } from "./components/MonthSummary";
import { DoughnutChart } from "./components/DoughnutChart";
import { TransactionList } from "./components/TransactionList";
import { TransactionFormModal } from "./components/TransactionFormModal";
import { CategoryManagerModal } from "./components/CategoryManagerModal";

export const App: React.FC = () => {
  const getInitialMonth = () => {
    const now = new Date();
    const y = now.getFullYear();
    const m = (now.getMonth() + 1).toString().padStart(2, "0");
    return `${y}-${m}`;
  };

  const [currentMonth, setCurrentMonth] = useState<string>(getInitialMonth());
  const [categories, setCategories] = useState<Category[]>([]);
  const [transactions, setTransactions] = useState<Transaction[]>([]);
  const [summary, setSummary] = useState<MonthSummaryType | null>(null);
  const [isLoading, setIsLoading] = useState<boolean>(true);
  const [globalError, setGlobalError] = useState<string | null>(null);

  // Modal controls
  const [isTxModalOpen, setIsTxModalOpen] = useState<boolean>(false);
  const [editingTransaction, setEditingTransaction] = useState<Transaction | null>(null);
  const [isCatModalOpen, setIsCatModalOpen] = useState<boolean>(false);

  // Load all data for current month
  const loadData = useCallback(async (month: string) => {
    setIsLoading(true);
    setGlobalError(null);
    try {
      const [cats, txs, sum] = await Promise.all([
        fetchCategories(),
        fetchTransactions(month),
        fetchSummary(month),
      ]);
      setCategories(cats);
      setTransactions(txs);
      setSummary(sum);
    } catch (err: unknown) {
      if (err instanceof Error) {
        setGlobalError(err.message);
      } else {
        setGlobalError("Failed to load financial data");
      }
    } finally {
      setIsLoading(false);
    }
  }, []);

  useEffect(() => {
    loadData(currentMonth);
  }, [currentMonth, loadData]);

  // Keyboard shortcut: pressing N opens the add form from anywhere,
  // but not while typing in an input, textarea, or select.
  useEffect(() => {
    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === "n" || e.key === "N") {
        if (e.ctrlKey || e.metaKey || e.altKey) return;
        const target = e.target as HTMLElement | null;
        if (target) {
          const tag = target.tagName ? target.tagName.toLowerCase() : "";
          if (
            tag === "input" ||
            tag === "textarea" ||
            tag === "select" ||
            target.isContentEditable
          ) {
            return;
          }
        }
        if (!isTxModalOpen && !isCatModalOpen) {
          e.preventDefault();
          handleOpenAddTx();
        }
      }
    };
    window.addEventListener("keydown", handleKeyDown);
    return () => window.removeEventListener("keydown", handleKeyDown);
  }, [isTxModalOpen, isCatModalOpen]);

  // Transaction Handlers
  const handleOpenAddTx = () => {
    setEditingTransaction(null);
    setIsTxModalOpen(true);
  };

  const handleEditTx = (tx: Transaction) => {
    setEditingTransaction(tx);
    setIsTxModalOpen(true);
  };

  const handleSaveTransaction = async (data: TransactionInput, id?: string) => {
    if (id) {
      await updateTransaction(id, data);
    } else {
      await createTransaction(data);
    }
    await loadData(currentMonth);
  };

  const handleDeleteTransaction = async (id: string) => {
    await deleteTransaction(id);
    await loadData(currentMonth);
  };

  // Category Handlers
  const handleAddCategory = async (data: CategoryCreateInput) => {
    await createCategory(data);
    const updatedCats = await fetchCategories();
    setCategories(updatedCats);
  };

  const handleDeleteCategory = async (id: string) => {
    await deleteCategory(id);
    const updatedCats = await fetchCategories();
    setCategories(updatedCats);
  };

  return (
    <div className="app-container">
      <header className="app-header">
        <div className="app-title-group">
          <h1>Personal Finance</h1>
          <p>Local tracker &bull; Single-user</p>
        </div>
        <div className="header-actions">
          {isLoading && (
            <span
              style={{
                alignSelf: "center",
                fontSize: "var(--font-size-xs)",
                color: "var(--color-text-muted)",
              }}
            >
              Loading...
            </span>
          )}
          <button
            type="button"
            className="btn"
            onClick={() => setIsCatModalOpen(true)}
          >
            Categories
          </button>
          <button
            type="button"
            className="btn btn-primary"
            onClick={handleOpenAddTx}
          >
            + Add Transaction
          </button>
        </div>
      </header>

      {globalError && (
        <div className="form-error">
          <strong>Error: </strong>
          {globalError}
        </div>
      )}

      <MonthSwitcher
        currentMonth={currentMonth}
        onMonthChange={(newMonth) => setCurrentMonth(newMonth)}
      />

      <MonthSummary
        totalExpense={summary ? summary.total_expense : 0}
        totalIncome={summary ? summary.total_income : 0}
        net={summary ? summary.net : 0}
      />

      <DoughnutChart
        totalExpense={summary ? summary.total_expense : 0}
        breakdown={summary ? summary.category_breakdown : []}
      />

      <TransactionList
        transactions={transactions}
        categories={categories}
        onEdit={handleEditTx}
        onDelete={handleDeleteTransaction}
        onOpenAddModal={handleOpenAddTx}
      />

      <TransactionFormModal
        isOpen={isTxModalOpen}
        onClose={() => setIsTxModalOpen(false)}
        onSave={handleSaveTransaction}
        categories={categories}
        initialData={editingTransaction}
        onOpenCategoryManager={() => {
          setIsTxModalOpen(false);
          setIsCatModalOpen(true);
        }}
      />

      <CategoryManagerModal
        isOpen={isCatModalOpen}
        onClose={() => setIsCatModalOpen(false)}
        categories={categories}
        onAddCategory={handleAddCategory}
        onDeleteCategory={handleDeleteCategory}
      />
    </div>
  );
};
export default App;
