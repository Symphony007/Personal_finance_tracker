import React, { createContext, useContext, useState, useCallback, useMemo } from 'react'

interface BalanceMaskContextValue {
  isMasked: boolean
  toggleMask: () => void
  setMasked: (masked: boolean) => void
}

const BalanceMaskContext = createContext<BalanceMaskContextValue>({
  isMasked: false,
  toggleMask: () => {},
  setMasked: () => {},
})

export function BalanceMaskProvider({ children }: { children: React.ReactNode }) {
  const [isMasked, setIsMasked] = useState(false)
  const toggleMask = useCallback(() => setIsMasked((prev) => !prev), [])
  const setMasked = useCallback((m: boolean) => setIsMasked(m), [])

  const value = useMemo(
    () => ({ isMasked, toggleMask, setMasked }),
    [isMasked, toggleMask, setMasked]
  )

  return <BalanceMaskContext.Provider value={value}>{children}</BalanceMaskContext.Provider>
}

export function useBalanceMask() {
  return useContext(BalanceMaskContext)
}
