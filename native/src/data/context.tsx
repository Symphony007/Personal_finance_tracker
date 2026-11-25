/**
 * React Context and custom hooks for DataProvider.
 * Listens to state mutations and triggers reactive updates across screens.
 */

import React, { createContext, useContext, useEffect, useState, useMemo, useCallback } from 'react'
import {
  DataProvider,
  UserProfile,
  Expense,
  Asset,
  InvestmentTx,
  Holding,
  PortfolioTotals,
  TypeAllocation,
  InsightsData,
} from './types'
import { defaultMockDataProvider } from './MockDataProvider'
import { defaultSqliteDataProvider } from './SqliteDataProvider'

export { defaultMockDataProvider, defaultSqliteDataProvider }

const DataContext = createContext<DataProvider>(defaultSqliteDataProvider)

export function DataProviderWrapper({
  provider = defaultSqliteDataProvider,
  children,
}: {
  provider?: DataProvider
  children: React.ReactNode
}) {
  return <DataContext.Provider value={provider}>{children}</DataContext.Provider>
}

export function useDataProvider(): DataProvider {
  return useContext(DataContext)
}

/**
 * Hook providing live user profile and update function.
 */
export function useProfile() {
  const provider = useDataProvider()
  const [profile, setProfile] = useState<UserProfile>({
    name: '',
    monthlyBudgetPaise: 0,
    currency: 'INR',
    reduceEffects: false,
  })

  const refresh = useCallback(() => {
    provider.getProfile().then(setProfile)
  }, [provider])

  useEffect(() => {
    refresh()
    return provider.subscribe(refresh)
  }, [provider, refresh])

  const updateProfile = useCallback(
    async (patch: Partial<UserProfile>) => {
      const updated = await provider.updateProfile(patch)
      setProfile(updated)
      return updated
    },
    [provider]
  )

  return { profile, updateProfile, refresh }
}

/**
 * Hook providing live expenses list and mutate actions.
 */
export function useExpenses() {
  const provider = useDataProvider()
  const [expenses, setExpenses] = useState<Expense[]>([])

  const refresh = useCallback(() => {
    provider.getExpenses().then(setExpenses)
  }, [provider])

  useEffect(() => {
    refresh()
    return provider.subscribe(refresh)
  }, [provider, refresh])

  const addExpense = useCallback(
    async (exp: Omit<Expense, 'id' | 'createdAt'>) => {
      return provider.addExpense(exp)
    },
    [provider]
  )

  const updateExpense = useCallback(
    async (id: string, patch: Partial<Omit<Expense, 'id' | 'createdAt'>>) => {
      return provider.updateExpense(id, patch)
    },
    [provider]
  )

  const deleteExpense = useCallback(
    async (id: string) => {
      return provider.deleteExpense(id)
    },
    [provider]
  )

  const restoreExpense = useCallback(
    async (expense: Expense) => {
      return provider.restoreExpense(expense)
    },
    [provider]
  )

  return { expenses, addExpense, updateExpense, deleteExpense, restoreExpense, refresh }
}

/**
 * Hook providing holdings, portfolio totals, and type allocation.
 */
export function usePortfolio() {
  const provider = useDataProvider()
  const [assets, setAssets] = useState<Asset[]>([])
  const [holdings, setHoldings] = useState<Holding[]>([])
  const [totals, setTotals] = useState<PortfolioTotals>({
    valuePaise: 0,
    investedPaise: 0,
    gainPaise: 0,
    gainPercentage: 0,
  })
  const [typeAllocation, setTypeAllocation] = useState<TypeAllocation[]>([])
  const [transactions, setTransactions] = useState<InvestmentTx[]>([])

  const refresh = useCallback(async () => {
    const [a, h, t, alloc, txs] = await Promise.all([
      provider.getAssets(),
      provider.getHoldings(),
      provider.getPortfolioTotals(),
      provider.getTypeAllocation(),
      provider.getInvestmentTxs(),
    ])
    setAssets(a)
    setHoldings(h)
    setTotals(t)
    setTypeAllocation(alloc)
    setTransactions(txs)
  }, [provider])

  useEffect(() => {
    refresh()
    return provider.subscribe(refresh)
  }, [provider, refresh])

  const addAsset = useCallback(
    async (asset: Omit<Asset, 'id'>) => {
      return provider.addAsset(asset)
    },
    [provider]
  )

  const removeAsset = useCallback(
    async (id: string) => {
      return provider.removeAsset(id)
    },
    [provider]
  )

  const addInvestmentTx = useCallback(
    async (tx: Omit<InvestmentTx, 'id' | 'createdAt'>) => {
      return provider.addInvestmentTx(tx)
    },
    [provider]
  )

  const deleteInvestmentTx = useCallback(
    async (id: string) => {
      return provider.deleteInvestmentTx(id)
    },
    [provider]
  )

  const restoreInvestmentTx = useCallback(
    async (tx: InvestmentTx) => {
      return provider.restoreInvestmentTx(tx)
    },
    [provider]
  )

  return {
    assets,
    holdings,
    totals,
    typeAllocation,
    transactions,
    addAsset,
    removeAsset,
    addInvestmentTx,
    deleteInvestmentTx,
    restoreInvestmentTx,
    refresh,
  }
}

/**
 * Hook providing insights data.
 */
export function useInsights() {
  const provider = useDataProvider()
  const [insights, setInsights] = useState<InsightsData | null>(null)

  const refresh = useCallback(() => {
    provider.getInsights().then(setInsights)
  }, [provider])

  useEffect(() => {
    refresh()
    return provider.subscribe(refresh)
  }, [provider, refresh])

  return { insights, refresh }
}

/**
 * Hook providing learned category corrections.
 */
export function useLearnedCategories() {
  const provider = useDataProvider()
  const [learned, setLearned] = useState<Record<string, string>>({})

  const refresh = useCallback(() => {
    provider.getLearnedCategories().then(setLearned)
  }, [provider])

  useEffect(() => {
    refresh()
    return provider.subscribe(refresh)
  }, [provider, refresh])

  const learn = useCallback(
    async (note: string, category: string) => {
      await provider.learnCategory(note, category)
      setLearned((prev) => ({ ...prev, [note]: category }))
    },
    [provider]
  )

  return { learned, learn, refresh }
}
