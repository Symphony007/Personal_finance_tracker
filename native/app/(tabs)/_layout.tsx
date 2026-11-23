/**
 * Tabs layout with CustomTabBar and smart FAB routing.
 */

import React from 'react'
import { Tabs, usePathname } from 'expo-router'
import { CustomTabBar } from '../../src/components/CustomTabBar'
import { useSheets } from '../../src/components/SheetContext'
import { TOKENS } from '../../src/theme/tokens'

export default function TabsLayout() {
  const pathname = usePathname()
  const { openAddExpense, openAddAsset } = useSheets()

  const handleFabPress = () => {
    if (pathname.includes('portfolio')) {
      openAddAsset()
    } else {
      openAddExpense()
    }
  }

  return (
    <Tabs
      tabBar={(props) => <CustomTabBar {...props} onFabPress={handleFabPress} />}
      screenOptions={{
        headerShown: false,
        sceneStyle: { backgroundColor: TOKENS.colors.canvas },
      }}
    >
      <Tabs.Screen name="index" options={{ title: 'Home' }} />
      <Tabs.Screen name="spending" options={{ title: 'Spending' }} />
      <Tabs.Screen name="portfolio" options={{ title: 'Portfolio' }} />
      <Tabs.Screen name="insights" options={{ title: 'Insights' }} />
    </Tabs>
  )
}
