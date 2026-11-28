import React, { createContext, useContext, useState, useMemo, useRef, useCallback } from 'react';

export interface PagerHandle {
  setScrollEnabled: (enabled: boolean) => void;
}

interface PagerLockContextType {
  swipeEnabled: boolean;
  setChartLocked: (locked: boolean) => void;
  setSheetLocked: (locked: boolean) => void;
  registerPager: (pagerInstance: PagerHandle | null) => void;
  lock: () => void;
  unlock: () => void;
}

const PagerLockContext = createContext<PagerLockContextType>({
  swipeEnabled: true,
  setChartLocked: () => {},
  setSheetLocked: () => {},
  registerPager: () => {},
  lock: () => {},
  unlock: () => {},
});

export function PagerLockProvider({ children }: { children: React.ReactNode }) {
  const [chartLocked, setChartLocked] = useState(false);
  const [sheetLocked, setSheetLocked] = useState(false);
  const pagerRef = useRef<PagerHandle | null>(null);

  const registerPager = useCallback((pagerInstance: PagerHandle | null) => {
    pagerRef.current = pagerInstance;
  }, []);

  const lock = useCallback(() => {
    try {
      pagerRef.current?.setScrollEnabled(false);
    } catch {}
  }, []);

  const unlock = useCallback(() => {
    try {
      pagerRef.current?.setScrollEnabled(true);
    } catch {}
  }, []);

  const swipeEnabled = !chartLocked && !sheetLocked;

  const value = useMemo(
    () => ({
      swipeEnabled,
      setChartLocked,
      setSheetLocked,
      registerPager,
      lock,
      unlock,
    }),
    [swipeEnabled, registerPager, lock, unlock]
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
