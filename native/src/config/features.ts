/**
 * Feature configuration and tab unlock controls.
 * Everything reads from here, so unlocking a tab later is a single line change.
 */

export const LIVE_TABS: readonly string[] = ['spending']

export const INITIAL_TAB: string = 'spending'

export const SMALL_SPEND_MAX_PAISE: number = 10000 // 100 rupees (in integer paise)

export function isTabLive(tabName: string): boolean {
  if (tabName === 'home') return LIVE_TABS.includes('home') || LIVE_TABS.includes('index')
  if (tabName === 'index') return LIVE_TABS.includes('index') || LIVE_TABS.includes('home')
  return LIVE_TABS.includes(tabName)
}
