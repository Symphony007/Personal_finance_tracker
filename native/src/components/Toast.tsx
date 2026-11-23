/**
 * Toast context and component.
 * Displays a floating undo toast for ~5 seconds when an item is deleted.
 */

import React, { createContext, useContext, useState, useRef, useCallback } from 'react'
import { View, Text, StyleSheet, Pressable } from 'react-native'
import { TOKENS } from '../theme/tokens'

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
      durationMs = 5000,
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
        <View style={styles.toastContainer} pointerEvents="box-none">
          <View style={styles.toast}>
            <Text style={styles.message} numberOfLines={2}>
              {toast.message}
            </Text>
            {toast.onAction ? (
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={toast.actionLabel}
                onPress={handleAction}
                style={({ pressed }) => [styles.actionButton, pressed && styles.actionPressed]}
              >
                <Text style={styles.actionText}>{toast.actionLabel}</Text>
              </Pressable>
            ) : null}
          </View>
        </View>
      ) : null}
    </ToastContext.Provider>
  )
}

const styles = StyleSheet.create({
  toastContainer: {
    position: 'absolute',
    bottom: 90, // Above floating tab bar
    left: TOKENS.spacing.lg,
    right: TOKENS.spacing.lg,
    alignItems: 'center',
    zIndex: 9999,
  },
  toast: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderColor: TOKENS.colors.borderFocus,
    borderWidth: 1,
    borderRadius: TOKENS.radii.lg,
    paddingVertical: TOKENS.spacing.sm,
    paddingHorizontal: TOKENS.spacing.lg,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    width: '100%',
    maxWidth: 420,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.35,
    shadowRadius: 10,
    elevation: 8,
  },
  message: {
    flex: 1,
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.sm,
    lineHeight: TOKENS.lineHeights.sm,
    color: TOKENS.colors.text,
    marginRight: TOKENS.spacing.md,
  },
  actionButton: {
    minHeight: 44,
    paddingHorizontal: TOKENS.spacing.md,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: TOKENS.radii.sm,
    backgroundColor: TOKENS.colors.limeSubtle,
  },
  actionPressed: {
    opacity: 0.7,
  },
  actionText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.lime,
  },
})
