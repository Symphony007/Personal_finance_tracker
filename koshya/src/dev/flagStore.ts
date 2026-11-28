import { useState, useEffect } from 'react';

export interface DebugFlags {
  skiaChart: boolean;
  pager: boolean;
  keepPagesMounted: boolean;
  headerCollapse: boolean;
  haptics: boolean;
  barAnimation: boolean;
  jsFpsOverlay: boolean;
  scrubPagerLock: boolean;
  scrubListLock: boolean;
  scrubTooltipText: boolean;
  scrubTooltip: boolean;
  scrubHaptics: boolean;
  scrubEnabled: boolean;
  bouncyMotion: boolean;
}

export const DEFAULT_DEBUG_FLAGS: DebugFlags = {
  skiaChart: true,
  pager: true,
  keepPagesMounted: true,
  headerCollapse: true,
  haptics: true,
  barAnimation: true,
  jsFpsOverlay: false,
  scrubPagerLock: true,
  scrubListLock: true,
  scrubTooltipText: true,
  scrubTooltip: true,
  scrubHaptics: true,
  scrubEnabled: true,
  bouncyMotion: true,
};

let currentFlags: DebugFlags = { ...DEFAULT_DEBUG_FLAGS };
const listeners = new Set<(flags: DebugFlags) => void>();

export function getDebugFlags(): DebugFlags {
  return currentFlags;
}

export function updateDebugFlags(newFlags: DebugFlags) {
  currentFlags = newFlags;
  listeners.forEach((listener) => {
    try {
      listener(newFlags);
    } catch {}
  });
}

export function subscribeDebugFlags(listener: (flags: DebugFlags) => void) {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
}

export function useBouncyMotion(): boolean {
  const [bouncy, setBouncy] = useState(currentFlags.bouncyMotion);

  useEffect(() => {
    return subscribeDebugFlags((flags) => {
      setBouncy(flags.bouncyMotion);
    });
  }, []);

  return bouncy;
}
