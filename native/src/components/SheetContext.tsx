/**
 * Global SheetContext.
 * Coordinates AddExpenseSheet, AddAssetSheet, and AssetDetailSheet.
 * Integrates Android BackHandler so back button closes open sheets first.
 */

import React, { createContext, useContext, useState, useEffect, useCallback } from 'react'
import { BackHandler } from 'react-native'
import { Expense } from '../modules/stats'
import { Holding } from '../modules/portfolio'
import { AddExpenseSheet } from './AddExpenseSheet'
import { AddAssetSheet } from './AddAssetSheet'
import { AssetDetailSheet } from './AssetDetailSheet'

interface SheetContextValue {
  openAddExpense: (expense?: Expense | null) => void
  openAddAsset: () => void
  openAssetDetail: (holding: Holding) => void
  closeAllSheets: () => void
}

const SheetContext = createContext<SheetContextValue>({
  openAddExpense: () => {},
  openAddAsset: () => {},
  openAssetDetail: () => {},
  closeAllSheets: () => {},
})

export function useSheets() {
  return useContext(SheetContext)
}

export function SheetProvider({ children }: { children: React.ReactNode }) {
  const [expenseSheetVisible, setExpenseSheetVisible] = useState(false)
  const [editingExpense, setEditingExpense] = useState<Expense | null>(null)

  const [assetSheetVisible, setAssetSheetVisible] = useState(false)

  const [detailSheetVisible, setDetailSheetVisible] = useState(false)
  const [selectedHolding, setSelectedHolding] = useState<Holding | null>(null)

  const anySheetOpen = expenseSheetVisible || assetSheetVisible || detailSheetVisible

  const closeAllSheets = useCallback(() => {
    setExpenseSheetVisible(false)
    setEditingExpense(null)
    setAssetSheetVisible(false)
    setDetailSheetVisible(false)
    setSelectedHolding(null)
  }, [])

  // Android back button closes open sheets first
  useEffect(() => {
    if (!anySheetOpen) return

    const onBackPress = () => {
      closeAllSheets()
      return true // Consume back press event
    }

    const sub = BackHandler.addEventListener('hardwareBackPress', onBackPress)
    return () => sub.remove()
  }, [anySheetOpen, closeAllSheets])

  const openAddExpense = useCallback((expense?: Expense | null) => {
    setEditingExpense(expense ?? null)
    setExpenseSheetVisible(true)
  }, [])

  const openAddAsset = useCallback(() => {
    setAssetSheetVisible(true)
  }, [])

  const openAssetDetail = useCallback((holding: Holding) => {
    setSelectedHolding(holding)
    setDetailSheetVisible(true)
  }, [])

  return (
    <SheetContext.Provider
      value={{
        openAddExpense,
        openAddAsset,
        openAssetDetail,
        closeAllSheets,
      }}
    >
      {children}

      <AddExpenseSheet
        visible={expenseSheetVisible}
        editingExpense={editingExpense}
        onClose={() => {
          setExpenseSheetVisible(false)
          setEditingExpense(null)
        }}
      />

      <AddAssetSheet
        visible={assetSheetVisible}
        onClose={() => setAssetSheetVisible(false)}
      />

      <AssetDetailSheet
        visible={detailSheetVisible}
        holding={selectedHolding}
        onClose={() => {
          setDetailSheetVisible(false)
          setSelectedHolding(null)
        }}
      />
    </SheetContext.Provider>
  )
}
