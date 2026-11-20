import { useState, useEffect, useCallback } from 'react'
import { BrowserRouter, Routes, Route, useNavigate } from 'react-router-dom'
import type { Account, Category } from './types'
import { api } from './api'
import { Sidebar } from './components/Sidebar'
import { QuickAddSheet } from './components/QuickAddSheet'
import { UndoToast } from './components/UndoToast'
import { OverviewPage } from './pages/OverviewPage'
import { TransactionsPage } from './pages/TransactionsPage'
import { ImportPage } from './pages/ImportPage'
import './App.css'

function AppContent() {
  const navigate = useNavigate()

  // Theme state
  const [theme, setTheme] = useState<'light' | 'dark'>(() => {
    if (typeof window !== 'undefined') {
      const params = new URLSearchParams(window.location.search)
      if (params.get('theme') === 'dark') return 'dark'
      if (params.get('theme') === 'light') return 'light'
      if (window.matchMedia('(prefers-color-scheme: dark)').matches) {
        return 'dark'
      }
    }
    return 'light'
  })

  // Global active month state (defaults to Nov 2026 matching our demo & current date)
  const [selectedYear, setSelectedYear] = useState<number>(() => new Date().getFullYear())
  const [selectedMonth, setSelectedMonth] = useState<number>(() => new Date().getMonth() + 1)

  // Accounts & Categories metadata
  const [accounts, setAccounts] = useState<Account[]>([])
  const [categories, setCategories] = useState<Category[]>([])

  // Quick Add sheet open state
  const [isQuickAddOpen, setIsQuickAddOpen] = useState(() => {
    if (typeof window !== 'undefined') {
      const params = new URLSearchParams(window.location.search)
      return params.get('quickadd') === 'true'
    }
    return false
  })

  // Undo Toast state
  const [undoToast, setUndoToast] = useState<{
    message: string
    action: () => Promise<void>
  } | null>(null)

  // Filter state for navigation from Import -> Transactions
  const [filterNeedsCategory, setFilterNeedsCategory] = useState(false)

  // Apply theme to html document
  useEffect(() => {
    document.documentElement.setAttribute('data-theme', theme)
  }, [theme])

  const toggleTheme = () => {
    setTheme((prev) => (prev === 'light' ? 'dark' : 'light'))
  }

  // Load basic metadata
  const loadMetadata = useCallback(async () => {
    try {
      const [accs, cats] = await Promise.all([api.getAccounts(), api.getCategories()])
      setAccounts(accs)
      setCategories(cats)
    } catch (err) {
      console.error('Failed to load initial metadata:', err)
    }
  }, [])

  useEffect(() => {
    loadMetadata()
  }, [loadMetadata])

  // Global 'N' keyboard shortcut for Quick Add
  useEffect(() => {
    function handleKeyDown(e: KeyboardEvent) {
      // Don't trigger if focus is inside an input, textarea, or select
      const target = e.target as HTMLElement
      if (
        target &&
        (target.tagName === 'INPUT' ||
          target.tagName === 'TEXTAREA' ||
          target.tagName === 'SELECT' ||
          target.isContentEditable)
      ) {
        return
      }

      if ((e.key === 'n' || e.key === 'N') && !e.ctrlKey && !e.metaKey && !e.altKey) {
        e.preventDefault()
        setIsQuickAddOpen(true)
      }
    }

    window.addEventListener('keydown', handleKeyDown)
    return () => window.removeEventListener('keydown', handleKeyDown)
  }, [])

  const handleSaveQuickAdd = async (data: {
    account_id: string
    amount_minor: number
    merchant_raw: string
    category_id: string | null
    ts: string
    direction: 'debit' | 'credit'
    source: string
  }) => {
    await api.createTransaction(data)
  }

  const handleShowUndoToast = (message: string, undoAction: () => Promise<void>) => {
    setUndoToast({
      message,
      action: undoAction,
    })
  }

  const handleNavigateToUncategorized = () => {
    setFilterNeedsCategory(true)
    navigate('/transactions')
  }

  return (
    <div className="app-container">
      <Sidebar
        onOpenQuickAdd={() => setIsQuickAddOpen(true)}
        currentTheme={theme}
        onToggleTheme={toggleTheme}
      />

      <main className="main-wrapper">
        <div className="main-column">
          <Routes>
            <Route
              path="/"
              element={
                <OverviewPage
                  currentYear={selectedYear}
                  currentMonth={selectedMonth}
                  onChangeMonth={(y, m) => {
                    setSelectedYear(y)
                    setSelectedMonth(m)
                  }}
                  onOpenQuickAdd={() => setIsQuickAddOpen(true)}
                />
              }
            />
            <Route
              path="/transactions"
              element={
                <TransactionsPage
                  categories={categories}
                  accounts={accounts}
                  onOpenQuickAdd={() => setIsQuickAddOpen(true)}
                  onShowUndoToast={handleShowUndoToast}
                  initialFilterUncategorized={filterNeedsCategory}
                />
              }
            />
            <Route
              path="/import"
              element={
                <ImportPage
                  accounts={accounts}
                  onNavigateToUncategorized={handleNavigateToUncategorized}
                />
              }
            />
          </Routes>
        </div>
      </main>

      {/* Global Quick Add Sheet */}
      <QuickAddSheet
        isOpen={isQuickAddOpen}
        onClose={() => setIsQuickAddOpen(false)}
        onSave={handleSaveQuickAdd}
        categories={categories}
        accounts={accounts}
      />

      {/* Global Undo Toast */}
      {undoToast && (
        <UndoToast
          message={undoToast.message}
          onUndo={async () => {
            await undoToast.action()
            setUndoToast(null)
          }}
          onDismiss={() => setUndoToast(null)}
        />
      )}
    </div>
  )
}

export default function App() {
  return (
    <BrowserRouter>
      <AppContent />
    </BrowserRouter>
  )
}
