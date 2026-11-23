import React, { createContext, useContext } from 'react'

export interface TabNavigationContextValue {
  activeTab: number
  goToTab: (index: number) => void
}

export const TabNavigationContext = createContext<TabNavigationContextValue>({
  activeTab: 0,
  goToTab: () => {},
})

export const useTabNavigation = () => useContext(TabNavigationContext)
