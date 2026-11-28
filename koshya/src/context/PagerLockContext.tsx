import React, { createContext, useContext, useState, useMemo } from 'react';

interface PagerLockContextType {
  swipeEnabled: boolean;
  setChartLocked: (locked: boolean) => void;
  setSheetLocked: (locked: boolean) => void;
}

const PagerLockContext = createContext<PagerLockContextType>({
  swipeEnabled: true,
  setChartLocked: () => {},
  setSheetLocked: () => {},
});

export function PagerLockProvider({ children }: { children: React.ReactNode }) {
  const [chartLocked, setChartLocked] = useState(false);
  const [sheetLocked, setSheetLocked] = useState(false);

  const swipeEnabled = !chartLocked && !sheetLocked;

  const value = useMemo(
    () => ({
      swipeEnabled,
      setChartLocked,
      setSheetLocked,
    }),
    [swipeEnabled]
  );

  return (
    <PagerLockContext.Provider value={value}>
      {children}
    </PagerLockContext.Provider>
  );
}

export function usePagerLock(): PagerLockContextType {
  return useContext(PagerLockContext);
}
