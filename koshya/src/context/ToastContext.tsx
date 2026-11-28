import React, { createContext, useContext, useState, useRef, useCallback } from 'react';
import {
  useSharedValue,
  withSpring,
  withTiming,
  useReducedMotion,
  runOnJS,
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

export const ToastContext = createContext<ToastContextValue>({
  showToast: () => {},
  hideToast: () => {},
});

export function useToast() {
  return useContext(ToastContext);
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

  return (
    <ToastContext.Provider value={{ showToast, hideToast }}>
      {children}
      {currentToast && (
        <Toast
          message={currentToast.message}
          actionLabel={currentToast.actionLabel}
          onAction={currentToast.onAction ? handleAction : undefined}
          translateY={translateY}
          opacity={opacity}
          visible={visible}
        />
      )}
    </ToastContext.Provider>
  );
}
