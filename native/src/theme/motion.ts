/**
 * Motion tokens and transition specifications for the visual & fluency overhaul.
 * All durations, easings, and springs MUST come from here.
 * Adheres strictly to DESIGN.md and honors reduce motion.
 */

import { Easing } from 'react-native-reanimated'

export const MOTION = {
  durations: {
    heroRoll: 700,
    chartDraw: 700,
    chartDashFade: 300,
    listExpand: 300,
    listCollapse: 300,
    monthFlip: 220,
    monthCrossFade: 180,
    undoToast: 4000,
    reducedFade: 150,
    fast: 120,
    base: 220,
    slow: 380,
  },

  offsets: {
    monthOffset: 8,
  },

  easings: {
    // Cubic ease-out for rolling numbers and drawing curves
    easeOut: Easing.out(Easing.cubic),
    easeInOut: Easing.inOut(Easing.quad),
    standard: Easing.bezier(0.2, 0, 0, 1),
    decelerate: Easing.out(Easing.exp),
    linear: Easing.linear,
  },

  springs: {
    // Snappy spring for quick responsive feedback
    snappy: {
      damping: 24,
      stiffness: 280,
      mass: 0.8,
    },
    // Gentle spring for modals, sheets and view transitions
    gentle: {
      damping: 20,
      stiffness: 160,
      mass: 1,
    },
    // Bouncy spring for accent highlights and micro-interactions
    bouncy: {
      damping: 14,
      stiffness: 200,
      mass: 0.9,
    },
    // Stretch spring for segmented controls (slight overshoot on gesture/tap)
    stretch: {
      damping: 18,
      stiffness: 220,
      mass: 0.85,
    },
  },
} as const
