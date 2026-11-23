/**
 * Motion tokens and transition constants for animations.
 * Provides unified timings, easings, and spring configurations.
 */

export const MOTION = {
  durations: {
    fast: 120,
    base: 220,
    slow: 380,
  },

  springs: {
    snappy: {
      damping: 24,
      stiffness: 280,
      mass: 0.8,
    },
    gentle: {
      damping: 20,
      stiffness: 160,
      mass: 1,
    },
    bouncy: {
      damping: 14,
      stiffness: 200,
      mass: 0.9,
    },
  },
} as const
