import React, { createContext, useContext, useState, useRef, useCallback, useMemo } from 'react';
import {
  useSharedValue,
  withSpring,
  withTiming,
  useReducedMotion,
  runOnJS,
  SharedValue,
} from 'react-native-reanimated';
import { springSnappy, springSoft } from '../design/theme';
import { Toast } from '../components/Toast';

export interface ToastConfig {
  message: string;
  actionLabel?: string;
  onAction?: () => void;
  durationMs?: number;
}

interface ToastContextValue {
  showToast: (config: ToastConfig) => void;
  hideToast: () => void;
}

interface ToastInternalContextValue {
  currentToast: ToastConfig | null;
  visible: boolean;
  translateY: SharedValue<number>;
  opacity: SharedValue<number>;
  handleAction: () => void;
}

export const ToastContext = createContext<ToastContextValue>({
  showToast: () => {},
  hideToast: () => {},
});

const ToastInternalContext = createContext<ToastInternalContextValue | null>(null);

export function useToast() {
  return useContext(ToastContext);
}

/**
 * ToastHost mounts the Toast component at the exact intended location
 * in the visual hierarchy (e.g. above TabBar and AddButton, but below modal sheets).
 */
export function ToastHost() {
  const ctx = useContext(ToastInternalContext);
  if (!ctx || !ctx.currentToast) return null;
  return (
    <Toast
      message={ctx.currentToast.message}
      actionLabel={ctx.currentToast.actionLabel}
      onAction={ctx.currentToast.onAction ? ctx.handleAction : undefined}
      translateY={ctx.translateY}
      opacity={ctx.opacity}
      visible={ctx.visible}
    />
  );
}

export function ToastProvider({ children }: { children: React.ReactNode }) {
  const [currentToast, setCurrentToast] = useState<ToastConfig | null>(null);
  const [visible, setVisible] = useState(false);

  const translateY = useSharedValue(16);
  const opacity = useSharedValue(0);
  const reducedMotion = useReducedMotion();

  const timerRef = useRef<ReturnType<typeof setTimeout> | null>(null);

  const hideToast = useCallback(() => {
    if (timerRef.current) {
      clearTimeout(timerRef.current);
      timerRef.current = null;
    }

    if (reducedMotion) {
      opacity.value = 0;
      translateY.value = 16;
      setVisible(false);
      setCurrentToast(null);
    } else {
      opacity.value = withTiming(0, { duration: 150 });
      translateY.value = withTiming(16, { duration: 150 }, (finished) => {
        if (finished) {
          runOnJS(setVisible)(false);
          runOnJS(setCurrentToast)(null);
        }
      });
    }
  }, [reducedMotion, opacity, translateY]);

  const showToast = useCallback(
    (config: ToastConfig) => {
      if (timerRef.current) {
        clearTimeout(timerRef.current);
        timerRef.current = null;
      }

      setCurrentToast(config);
      setVisible(true);

      if (reducedMotion) {
        opacity.value = 1;
        translateY.value = 0;
      } else {
        translateY.value = 16;
        opacity.value = 0;
        translateY.value = withSpring(0, springSnappy);
        opacity.value = withTiming(1, { duration: 150 });
      }

      const duration = config.durationMs ?? 4000;
      timerRef.current = setTimeout(() => {
        hideToast();
      }, duration);
    },
    [hideToast, reducedMotion, opacity, translateY]
  );

  const handleAction = useCallback(() => {
    if (currentToast?.onAction) {
      currentToast.onAction();
    }
    hideToast();
  }, [currentToast, hideToast]);

  const publicValue = useMemo<ToastContextValue>(
    () => ({ showToast, hideToast }),
    [showToast, hideToast]
  );

  const internalValue = useMemo<ToastInternalContextValue>(
    () => ({
      currentToast,
      visible,
      translateY,
      opacity,
      handleAction,
    }),
    [currentToast, visible, translateY, opacity, handleAction]
  );

  return (
    <ToastContext.Provider value={publicValue}>
      <ToastInternalContext.Provider value={internalValue}>
        {children}
      </ToastInternalContext.Provider>
    </ToastContext.Provider>
  );
}
