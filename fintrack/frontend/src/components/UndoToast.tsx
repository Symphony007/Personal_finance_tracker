import React, { useEffect } from 'react'
import { RotateCcw, X } from 'lucide-react'

interface UndoToastProps {
  message: string
  onUndo: () => void
  onDismiss: () => void
  durationMs?: number
}

export const UndoToast: React.FC<UndoToastProps> = ({
  message,
  onUndo,
  onDismiss,
  durationMs = 5000,
}) => {
  useEffect(() => {
    const timer = setTimeout(() => {
      onDismiss()
    }, durationMs)
    return () => clearTimeout(timer)
  }, [onDismiss, durationMs])

  return (
    <div className="undo-toast" role="status">
      <span className="toast-message">{message}</span>
      <div className="toast-actions">
        <button onClick={onUndo} className="toast-undo-btn">
          <RotateCcw size={14} strokeWidth={1.5} />
          <span>Undo</span>
        </button>
        <button onClick={onDismiss} className="toast-close-btn" aria-label="Dismiss">
          <X size={14} strokeWidth={1.5} />
        </button>
      </div>
    </div>
  )
}
