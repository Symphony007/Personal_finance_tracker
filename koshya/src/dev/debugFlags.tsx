import React, {
  createContext,
  useContext,
  useState,
  useEffect,
  useCallback,
  useRef,
  ReactNode,
} from 'react';
import {
  View,
  Text as RNText,
  StyleSheet,
  AppState,
  AppStateStatus,
} from 'react-native';
import { safeGetItem, safeSetItem } from '../utils/secureStore';
import { setHapticsEnabled } from '../utils/haptics';
import {
  getStoredBreadcrumbsAsync,
  clearStoredBreadcrumbs,
  BreadcrumbItem,
} from './breadcrumbs';
import { colors, space, radius } from '../design/theme';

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

export { IS_DEBUG } from './debugConfig';
import { IS_DEBUG } from './debugConfig';

const DEBUG_FLAGS_STORAGE_KEY = 'koshya.debugflags.v0';
const LAST_RUN_STORAGE_KEY = 'koshya.lastRun';
const UNEXPECTED_END_COUNT_KEY = 'koshya.unexpectedEndCount';

export interface CrashReport {
  time: string;
  lastPage: string;
  breadcrumbs?: BreadcrumbItem[];
}

interface DebugFlagsContextType {
  flags: DebugFlags;
  setFlag: (key: keyof DebugFlags, value: boolean) => void;
  isLoaded: boolean;
  crashReport: CrashReport | null;
  dismissCrashReport: () => void;
  recordPageChange: (page: string) => void;
}

const DebugFlagsContext = createContext<DebugFlagsContextType>({
  flags: DEFAULT_DEBUG_FLAGS,
  setFlag: () => {},
  isLoaded: true,
  crashReport: null,
  dismissCrashReport: () => {},
  recordPageChange: () => {},
});

/**
 * JS-thread FPS overlay measured with requestAnimationFrame.
 * Updates roughly twice per second (~500ms). Dev only.
 */
function nowMs(): number {
  return typeof performance !== 'undefined' && typeof performance.now === 'function'
    ? performance.now()
    : Date.now();
}

function JsFpsOverlay() {
  const [fps, setFps] = useState<number>(60);
  const frameCountRef = useRef(0);
  const lastTimeRef = useRef(nowMs());
  const rafIdRef = useRef<number | null>(null);

  useEffect(() => {
    let active = true;

    const loop = (now: number) => {
      frameCountRef.current++;
      const currentNow = typeof now === 'number' && now > 0 ? now : nowMs();
      const elapsed = currentNow - lastTimeRef.current;

      if (elapsed >= 500) {
        const measuredFps = Math.round((frameCountRef.current * 1000) / elapsed);
        if (active) {
          setFps(measuredFps);
        }
        frameCountRef.current = 0;
        lastTimeRef.current = currentNow;
      }

      if (active) {
        rafIdRef.current = requestAnimationFrame(loop);
      }
    };

    lastTimeRef.current = nowMs();
    rafIdRef.current = requestAnimationFrame(loop);

    return () => {
      active = false;
      if (rafIdRef.current !== null) {
        cancelAnimationFrame(rafIdRef.current);
      }
    };
  }, []);

  return (
    <View pointerEvents="none" style={styles.fpsOverlay}>
      <RNText style={styles.fpsText}>JS: {fps} fps</RNText>
    </View>
  );
}

export function DebugFlagsProvider({ children }: { children: ReactNode }) {
  const [flags, setFlags] = useState<DebugFlags>(DEFAULT_DEBUG_FLAGS);
  const [isLoaded, setIsLoaded] = useState<boolean>(!IS_DEBUG);
  const [crashReport, setCrashReport] = useState<CrashReport | null>(null);

  const activePageRef = useRef<string>('Home');
  const startedAtRef = useRef<string>(new Date().toISOString());

  // 1. Load flags & check crash marker on mount
  useEffect(() => {
    if (!IS_DEBUG) {
      setIsLoaded(true);
      return;
    }

    let isMounted = true;

    async function initializeDevState() {
      try {
        // A. Load debug flags with timeout and safe fallback
        const rawFlags = await safeGetItem(DEBUG_FLAGS_STORAGE_KEY);
        if (rawFlags) {
          try {
            const parsed = JSON.parse(rawFlags);
            if (parsed && typeof parsed === 'object') {
              const merged: DebugFlags = {
                skiaChart: typeof parsed.skiaChart === 'boolean' ? parsed.skiaChart : DEFAULT_DEBUG_FLAGS.skiaChart,
                pager: typeof parsed.pager === 'boolean' ? parsed.pager : DEFAULT_DEBUG_FLAGS.pager,
                keepPagesMounted: typeof parsed.keepPagesMounted === 'boolean' ? parsed.keepPagesMounted : DEFAULT_DEBUG_FLAGS.keepPagesMounted,
                headerCollapse: typeof parsed.headerCollapse === 'boolean' ? parsed.headerCollapse : DEFAULT_DEBUG_FLAGS.headerCollapse,
                haptics: typeof parsed.haptics === 'boolean' ? parsed.haptics : DEFAULT_DEBUG_FLAGS.haptics,
                barAnimation: typeof parsed.barAnimation === 'boolean' ? parsed.barAnimation : DEFAULT_DEBUG_FLAGS.barAnimation,
                jsFpsOverlay: typeof parsed.jsFpsOverlay === 'boolean' ? parsed.jsFpsOverlay : DEFAULT_DEBUG_FLAGS.jsFpsOverlay,
                scrubPagerLock: typeof parsed.scrubPagerLock === 'boolean' ? parsed.scrubPagerLock : DEFAULT_DEBUG_FLAGS.scrubPagerLock,
                scrubListLock: typeof parsed.scrubListLock === 'boolean' ? parsed.scrubListLock : DEFAULT_DEBUG_FLAGS.scrubListLock,
                scrubTooltipText: typeof parsed.scrubTooltipText === 'boolean' ? parsed.scrubTooltipText : DEFAULT_DEBUG_FLAGS.scrubTooltipText,
                scrubTooltip: typeof parsed.scrubTooltip === 'boolean' ? parsed.scrubTooltip : DEFAULT_DEBUG_FLAGS.scrubTooltip,
                scrubHaptics: typeof parsed.scrubHaptics === 'boolean' ? parsed.scrubHaptics : DEFAULT_DEBUG_FLAGS.scrubHaptics,
                scrubEnabled: typeof parsed.scrubEnabled === 'boolean' ? parsed.scrubEnabled : DEFAULT_DEBUG_FLAGS.scrubEnabled,
                bouncyMotion: typeof parsed.bouncyMotion === 'boolean' ? parsed.bouncyMotion : DEFAULT_DEBUG_FLAGS.bouncyMotion,
              };
              if (isMounted) {
                setFlags(merged);
                setHapticsEnabled(merged.haptics);
              }
            }
          } catch (parseErr) {
            console.warn('[DebugFlags] Failed to parse debug flags:', parseErr);
          }
        }

        // B. Check crash marker (koshya.lastRun) with timeout and safe fallback
        const rawLastRun = await safeGetItem(LAST_RUN_STORAGE_KEY);
        if (rawLastRun) {
          try {
            const lastRun = JSON.parse(rawLastRun);
            if (lastRun && lastRun.state === 'active') {
              // Previous session ended unexpectedly without a clean exit
              let count = 0;
              try {
                const rawCount = await safeGetItem(UNEXPECTED_END_COUNT_KEY);
                count = rawCount ? parseInt(rawCount, 10) || 0 : 0;
              } catch {}
              count += 1;
              safeSetItem(UNEXPECTED_END_COUNT_KEY, String(count)).catch(() => {});

              let formattedTime = 'earlier';
              try {
                if (lastRun.startedAt) {
                  const date = new Date(lastRun.startedAt);
                  formattedTime = date.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });
                }
              } catch {}

              let storedCrumbs: BreadcrumbItem[] = [];
              try {
                storedCrumbs = await getStoredBreadcrumbsAsync();
              } catch {}

              if (isMounted) {
                setCrashReport({
                  time: formattedTime,
                  lastPage: lastRun.lastPage || 'Unknown',
                  breadcrumbs: storedCrumbs.slice(-8),
                });
              }
            }
          } catch (crashErr) {
            console.warn('[DebugFlags] Failed to parse crash marker:', crashErr);
          }
        }

        // Initialize new active session
        const nowIso = new Date().toISOString();
        startedAtRef.current = nowIso;
        safeSetItem(
          LAST_RUN_STORAGE_KEY,
          JSON.stringify({
            state: 'active',
            startedAt: nowIso,
            lastPage: activePageRef.current,
          })
        ).catch(() => {});
      } catch (err) {
        console.warn('[DebugFlags] Unexpected error during initializeDevState:', err);
      } finally {
        // ALWAYS mark debug flags as loaded, so startup is never blocked
        if (isMounted) {
          setIsLoaded(true);
        }
      }
    }

    initializeDevState();

    // C. Monitor AppState changes to mark clean shutdown
    const handleAppStateChange = async (nextState: AppStateStatus) => {
      try {
        if (nextState === 'background' || nextState === 'inactive') {
          await safeSetItem(
            LAST_RUN_STORAGE_KEY,
            JSON.stringify({
              state: 'clean',
              startedAt: startedAtRef.current,
              lastPage: activePageRef.current,
            })
          );
        } else if (nextState === 'active') {
          await safeSetItem(
            LAST_RUN_STORAGE_KEY,
            JSON.stringify({
              state: 'active',
              startedAt: startedAtRef.current,
              lastPage: activePageRef.current,
            })
          );
        }
      } catch {}
    };

    const sub = AppState.addEventListener('change', handleAppStateChange);

    return () => {
      isMounted = false;
      sub.remove();
    };
  }, []);

  const setFlag = useCallback((key: keyof DebugFlags, value: boolean) => {
    if (!IS_DEBUG) return;
    setFlags((prev) => {
      const next = { ...prev, [key]: value };
      if (key === 'haptics') {
        setHapticsEnabled(value);
      }
      safeSetItem(DEBUG_FLAGS_STORAGE_KEY, JSON.stringify(next)).catch(() => {});
      return next;
    });
  }, []);

  const dismissCrashReport = useCallback(() => {
    clearStoredBreadcrumbs();
    setCrashReport(null);
  }, []);

  const recordPageChange = useCallback((page: string) => {
    activePageRef.current = page;
    if (!IS_DEBUG) return;
    try {
      safeSetItem(
        LAST_RUN_STORAGE_KEY,
        JSON.stringify({
          state: 'active',
          startedAt: startedAtRef.current,
          lastPage: page,
        })
      ).catch(() => {});
    } catch {}
  }, []);

  return (
    <DebugFlagsContext.Provider
      value={{
        flags,
        setFlag,
        isLoaded,
        crashReport,
        dismissCrashReport,
        recordPageChange,
      }}
    >
      {children}
      {IS_DEBUG && flags.jsFpsOverlay && <JsFpsOverlay />}
    </DebugFlagsContext.Provider>
  );
}

export function useDebugFlags(): DebugFlagsContextType {
  return useContext(DebugFlagsContext);
}

const styles = StyleSheet.create({
  fpsOverlay: {
    position: 'absolute',
    top: 48,
    right: 12,
    backgroundColor: colors.surface3,
    borderWidth: 1,
    borderColor: colors.lineStrong,
    borderRadius: radius.row,
    paddingHorizontal: space.sm,
    paddingVertical: 2,
    zIndex: 9999,
  },
  fpsText: {
    color: colors.text1,
    fontSize: 11,
    fontVariant: ['tabular-nums'],
    fontWeight: '500',
  },
});
