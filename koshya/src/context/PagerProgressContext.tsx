import React, { createContext, useContext } from 'react';
import type { SharedValue } from 'react-native-reanimated';

export const PagerProgressContext = createContext<SharedValue<number> | null>(null);

export function usePagerProgress(): SharedValue<number> | null {
  return useContext(PagerProgressContext);
}
