/**
 * Hook to determine whether reduce-motion is enabled.
 * Combines OS AccessibilityInfo.isReduceMotionEnabled() with the Developer toggle in Profile (profile.reduceEffects).
 */

import { useState, useEffect } from 'react'
import { AccessibilityInfo } from 'react-native'
import { useProfile } from '../data/context'

export function useReduceMotion(): boolean {
  const [osReduceMotion, setOsReduceMotion] = useState(false)
  let devReduceMotion = false

  try {
    const { profile } = useProfile()
    devReduceMotion = !!profile.reduceEffects
  } catch {
    // If called outside ProfileProvider context
    devReduceMotion = false
  }

  useEffect(() => {
    let mounted = true
    AccessibilityInfo.isReduceMotionEnabled()
      .then((enabled) => {
        if (mounted) setOsReduceMotion(enabled)
      })
      .catch(() => {})

    const subscription = AccessibilityInfo.addEventListener(
      'reduceMotionChanged',
      (enabled) => {
        if (mounted) setOsReduceMotion(enabled)
      }
    )

    return () => {
      mounted = false
      subscription?.remove()
    }
  }, [])

  return osReduceMotion || devReduceMotion
}
