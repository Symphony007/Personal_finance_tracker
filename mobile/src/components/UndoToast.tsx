import React, { useEffect } from 'react'

interface UndoToastProps {
  message?: string
  onUndo: () => void
  onDismiss: () => void
  durationMs?: number
}

export const UndoToast: React.FC<UndoToastProps> = ({
  message = 'Expense deleted',
  onUndo,
  onDismiss,
  durationMs = 5000,
}) => {
  useEffect(() => {
    const timer = setTimeout(() => {
      onDismiss()
    }, durationMs)
    return () => clearTimeout(timer)
  }, [durationMs, onDismiss])

  return (
    <div
      role="status"
      aria-live="polite"
      className="fixed z-50 bottom-6 left-1/2 -translate-x-1/2 w-[calc(100%-2.5rem)] max-w-sm bg-[#1e2023] border border-[#27282b] rounded-2xl px-4 py-3 flex items-center justify-between shadow-2xl"
    >
      <span className="text-sm font-medium text-[#ededec]">{message}</span>
      <button
        type="button"
        onClick={onUndo}
        className="min-h-[44px] min-w-[44px] px-3 flex items-center justify-center text-sm font-semibold text-[#c8f542] hover:underline focus-visible:outline-2 focus-visible:outline-[#c8f542] rounded-lg"
      >
        Undo
      </button>
    </div>
  )
}
