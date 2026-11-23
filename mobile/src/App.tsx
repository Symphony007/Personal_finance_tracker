import React, { useState, useEffect, useCallback, useRef } from 'react'
import { Expense } from './modules/stats'
import { UserProfile, defaultStorageEngine } from './modules/storage'
import { learnCategory } from './modules/categorize'
import { TopBar } from './components/TopBar'
import { SpendingScreen } from './components/SpendingScreen'
import { ExpenseSheet } from './components/ExpenseSheet'
import { ProfileScreen } from './components/ProfileScreen'
import { UndoToast } from './components/UndoToast'

export default function App() {
  const [expenses, setExpenses] = useState<Expense[]>([])
  const [profile, setProfile] = useState<UserProfile>({ name: '', monthlyBudgetPaise: 0 })
  const [learnedCategories, setLearnedCategories] = useState<Record<string, string>>({})
  const [isLoading, setIsLoading] = useState(true)

  // Navigation: Spending is main, profile avatar opens Profile
  const [activeScreen, setActiveScreen] = useState<'spending' | 'profile'>('spending')

  // Add / Edit sheet state
  const [isSheetOpen, setIsSheetOpen] = useState(false)
  const [editingExpense, setEditingExpense] = useState<Expense | null>(null)

  // Undo delete state
  const [pendingDelete, setPendingDelete] = useState<Expense | null>(null)
  const pendingDeleteRef = useRef<Expense | null>(null)
  pendingDeleteRef.current = pendingDelete

  // Load initial data from storage
  const loadData = useCallback(async () => {
    setIsLoading(true);
    try {
      const [storedExpenses, storedProfile, storedLearned] = await Promise.all([
        defaultStorageEngine.loadExpenses(),
        defaultStorageEngine.loadProfile(),
        defaultStorageEngine.loadLearnedCategories(),
      ]);
      setExpenses(storedExpenses);
      setProfile(storedProfile);
      setLearnedCategories(storedLearned);
    } finally {
      setIsLoading(false);
    }
  }, [])

  useEffect(() => {
    loadData()
  }, [loadData])

  // Finalize any pending deletion to storage
  const finalizePendingDelete = useCallback(async () => {
    const item = pendingDeleteRef.current
    if (!item) return
    setPendingDelete(null)
    // The expense was already removed from UI state; ensure storage matches
    setExpenses((current) => {
      const updated = current.filter((e) => e.id !== item.id)
      defaultStorageEngine.saveExpenses(updated).catch(() => {})
      return updated
    })
  }, [])

  // Open add sheet
  const handleOpenAdd = () => {
    // If there is an undo toast active, finalize it first
    if (pendingDelete) {
      finalizePendingDelete()
    }
    setEditingExpense(null)
    setIsSheetOpen(true)
  }

  // Open edit sheet
  const handleOpenEdit = (expense: Expense) => {
    if (pendingDelete) {
      finalizePendingDelete()
    }
    setEditingExpense(expense)
    setIsSheetOpen(true)
  }

  // Save (Add or Update)
  const handleSaveExpense = async (
    data: {
      amountPaise: number
      note: string
      category: string
      date: string
      method: 'upi' | 'cash'
    },
    addAnother?: boolean
  ) => {
    let updatedExpenses: Expense[]

    if (editingExpense) {
      // Update existing
      updatedExpenses = expenses.map((e) =>
        e.id === editingExpense.id
          ? {
              ...e,
              amountPaise: data.amountPaise,
              note: data.note,
              category: data.category,
              date: data.date,
              method: data.method,
            }
          : e
      )
    } else {
      // Add new
      const newExpense: Expense = {
        id: crypto.randomUUID(),
        amountPaise: data.amountPaise,
        note: data.note,
        category: data.category,
        date: data.date,
        method: data.method,
        createdAt: new Date().toISOString(),
      }
      updatedExpenses = [newExpense, ...expenses]
    }

    setExpenses(updatedExpenses)
    await defaultStorageEngine.saveExpenses(updatedExpenses)

    // Remember category rule if note provided
    if (data.note.trim()) {
      const updatedLearned = learnCategory(data.note, data.category, learnedCategories)
      setLearnedCategories(updatedLearned)
      await defaultStorageEngine.saveLearnedCategories(updatedLearned)
    }

    if (!addAnother) {
      setIsSheetOpen(false)
      setEditingExpense(null)
    }
  }

  // Delete with Undo toast (Task 7)
  const handleRequestDelete = (expense: Expense) => {
    // Finalize previous pending delete if any
    if (pendingDelete) {
      finalizePendingDelete()
    }

    // Optimistically remove from state and display toast
    setExpenses((current) => current.filter((e) => e.id !== expense.id))
    setPendingDelete(expense)
  }

  const handleUndoDelete = async () => {
    const item = pendingDelete
    if (!item) return

    setPendingDelete(null)
    // Restore item
    const restored = [item, ...expenses].sort((a, b) => {
      const comp = b.date.localeCompare(a.date)
      if (comp !== 0) return comp
      return b.createdAt.localeCompare(a.createdAt)
    })
    setExpenses(restored)
    await defaultStorageEngine.saveExpenses(restored)
  }

  const handleDismissToast = () => {
    finalizePendingDelete()
  }

  // Profile Handlers
  const handleUpdateProfile = async (newProfile: UserProfile) => {
    setProfile(newProfile)
    await defaultStorageEngine.saveProfile(newProfile)
  }

  const handleExportData = async () => {
    return defaultStorageEngine.exportAll()
  }

  const handleImportData = async (raw: unknown) => {
    const res = await defaultStorageEngine.importAll(raw)
    if (res.success) {
      await loadData()
    }
    return res
  }

  const handleResetLearned = async () => {
    setLearnedCategories({})
    await defaultStorageEngine.saveLearnedCategories({})
  }

  const handleClearAllData = async () => {
    await defaultStorageEngine.clearAll()
    setExpenses([])
    setProfile({ name: '', monthlyBudgetPaise: 0 })
    setLearnedCategories({})
  }

  return (
    <div className="min-h-dvh bg-[#0d0e0f] text-[#ededec] flex flex-col items-center">
      <div className="w-full max-w-md min-h-dvh flex flex-col relative">
        {/* Top bar with Profile navigation */}
        <TopBar
          title={activeScreen === 'spending' ? 'Spending' : 'Profile'}
          subtitle={
            activeScreen === 'spending'
              ? new Date().toLocaleDateString('en-IN', { month: 'long', year: 'numeric' })
              : 'Local & private settings'
          }
          profile={profile}
          isProfileOpen={activeScreen === 'profile'}
          onToggleProfile={() =>
            setActiveScreen((curr) => (curr === 'spending' ? 'profile' : 'spending'))
          }
        />

        {/* Main Content */}
        <main className="flex-1">
          {isLoading ? (
            <div className="p-8 text-center text-sm text-[#a1a1a6]">Loading your finances...</div>
          ) : activeScreen === 'spending' ? (
            <SpendingScreen
              expenses={expenses}
              profile={profile}
              onOpenAddSheet={handleOpenAdd}
              onEditExpense={handleOpenEdit}
              onRequestDelete={handleRequestDelete}
            />
          ) : (
            <ProfileScreen
              profile={profile}
              expensesCount={expenses.length}
              learnedCount={Object.keys(learnedCategories).length}
              onUpdateProfile={handleUpdateProfile}
              onExportData={handleExportData}
              onImportData={handleImportData}
              onResetLearned={handleResetLearned}
              onClearAllData={handleClearAllData}
              onBack={() => setActiveScreen('spending')}
            />
          )}
        </main>

        {/* Add / Edit Bottom Sheet */}
        <ExpenseSheet
          isOpen={isSheetOpen}
          initialExpense={editingExpense}
          learnedCategories={learnedCategories}
          onClose={() => {
            setIsSheetOpen(false)
            setEditingExpense(null)
          }}
          onSave={handleSaveExpense}
        />

        {/* Undo Delete Toast (5 seconds) */}
        {pendingDelete && (
          <UndoToast
            message={`Deleted "${pendingDelete.note || pendingDelete.category}"`}
            onUndo={handleUndoDelete}
            onDismiss={handleDismissToast}
            durationMs={5000}
          />
        )}
      </div>
    </div>
  )
}
