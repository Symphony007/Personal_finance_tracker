/**
 * Toast context and component.
 * Displays a floating undo toast for 4 seconds when an item is deleted.
 * Features a hairline timer bar at the bottom that shrinks from 100% to 0% over 4 seconds.
 * Adheres strictly to MOTION.durations.undoToast and respects useReduceMotion().
 */

import React, { createContext, useContext, useState, useRef, useCallback, useEffect } from 'react'
import { View, Text, StyleSheet, Pressable } from 'react-native'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
  Easing,
} from 'react-native-reanimated'
import { TOKENS } from '../theme/tokens'
import { MOTION } from '../theme/motion'
import { useReduceMotion } from '../hooks/useReduceMotion'

interface ToastState {
  id: number
  message: string
  actionLabel?: string
  onAction?: () => void
}

interface ToastContextValue {
  showToast: (options: {
    message: string
    actionLabel?: string
    onAction?: () => void
    durationMs?: number
  }) => void
  hideToast: () => void
}

const ToastContext = createContext<ToastContextValue>({
  showToast: () => {},
  hideToast: () => {},
})

export function useToast() {
  return useContext(ToastContext)
}

function ToastBanner({
  toast,
  durationMs,
  onAction,
  onDismiss,
}: {
  toast: ToastState
  durationMs: number
  onAction: () => void
  onDismiss: () => void
}) {
  const isReduceMotion = useReduceMotion()
  const timerWidth = useSharedValue(1)
  const toastOpacity = useSharedValue(isReduceMotion ? 1 : 0)

  useEffect(() => {
    if (isReduceMotion) {
      toastOpacity.value = 1
      timerWidth.value = 0
    } else {
      toastOpacity.value = withTiming(1, { duration: MOTION.durations.fast })
      timerWidth.value = 1
      timerWidth.value = withTiming(0, {
        duration: durationMs,
        easing: Easing.linear,
      })
    }
  }, [toast.id, durationMs, isReduceMotion, timerWidth, toastOpacity])

  const toastAnimatedStyle = useAnimatedStyle(() => ({
    opacity: toastOpacity.value,
  }))

  const timerAnimatedStyle = useAnimatedStyle(() => ({
    width: `${timerWidth.value * 100}%` as const,
  }))

  return (
    <Animated.View style={[styles.toastContainer, toastAnimatedStyle]} pointerEvents="box-none">
      <View style={styles.toast}>
        <Text style={styles.message} numberOfLines={2}>
          {toast.message}
        </Text>
        {toast.onAction ? (
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={toast.actionLabel}
            onPress={onAction}
            style={({ pressed }) => [styles.actionButton, pressed && styles.actionPressed]}
          >
            <Text style={styles.actionText}>{toast.actionLabel}</Text>
          </Pressable>
        ) : null}

        {/* Hairline timer bar at the bottom */}
        <Animated.View style={[styles.timerBar, timerAnimatedStyle]} />
      </View>
    </Animated.View>
  )
}

export function ToastProvider({ children }: { children: React.ReactNode }) {
  const [toast, setToast] = useState<ToastState | null>(null)
  const timerRef = useRef<ReturnType<typeof setTimeout> | null>(null)

  const hideToast = useCallback(() => {
    if (timerRef.current) {
      clearTimeout(timerRef.current)
      timerRef.current = null
    }
    setToast(null)
  }, [])

  const showToast = useCallback(
    ({
      message,
      actionLabel = 'Undo',
      onAction,
      durationMs = MOTION.durations.undoToast,
    }: {
      message: string
      actionLabel?: string
      onAction?: () => void
      durationMs?: number
    }) => {
      if (timerRef.current) {
        clearTimeout(timerRef.current)
      }

      setToast({
        id: Date.now(),
        message,
        actionLabel,
        onAction,
      })

      timerRef.current = setTimeout(() => {
        setToast(null)
        timerRef.current = null
      }, durationMs)
    },
    []
  )

  const handleAction = () => {
    if (toast?.onAction) {
      toast.onAction()
    }
    hideToast()
  }

  return (
    <ToastContext.Provider value={{ showToast, hideToast }}>
      {children}
      {toast ? (
        <ToastBanner
          key={toast.id}
          toast={toast}
          durationMs={MOTION.durations.undoToast}
          onAction={handleAction}
          onDismiss={hideToast}
        />
      ) : null}
    </ToastContext.Provider>
  )
}

const styles = StyleSheet.create({
  toastContainer: {
    position: 'absolute',
    bottom: 90, // Positioned clearly above floating tab bar
    left: TOKENS.spacing.lg,
    right: TOKENS.spacing.lg,
    alignItems: 'center',
    zIndex: 9999,
  },
  toast: {
    backgroundColor: TOKENS.colors.s2,
    borderColor: TOKENS.colors.hairline,
    borderWidth: 1,
    borderRadius: TOKENS.radii.md,
    paddingVertical: 12,
    paddingHorizontal: 16,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    width: '100%',
    maxWidth: 420,
    position: 'relative',
    overflow: 'hidden',
  },
  message: {
    flex: 1,
    fontFamily: TOKENS.fonts.regular,
    fontSize: 13,
    color: TOKENS.colors.text,
    marginRight: TOKENS.spacing.md,
  },
  actionButton: {
    minHeight: 32,
    paddingHorizontal: 12,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: TOKENS.radii.sm,
    backgroundColor: 'rgba(200, 245, 66, 0.12)',
  },
  actionPressed: {
    opacity: 0.7,
  },
  actionText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 12.5,
    color: TOKENS.colors.lime,
  },
  timerBar: {
    position: 'absolute',
    bottom: 0,
    left: 0,
    height: 1.5,
    backgroundColor: TOKENS.colors.lime,
  },
})
