import { describe, it, expect, vi } from 'vitest'

vi.mock('react-native-reanimated', () => ({
  Easing: {
    out: (fn: any) => fn,
    inOut: (fn: any) => fn,
    cubic: 'cubic',
    quad: 'quad',
    bezier: () => 'bezier',
    exp: 'exp',
    linear: 'linear',
  },
}))

import { MOTION } from './motion'

describe('Motion Design System', () => {
  it('defines exact durations conforming to DESIGN.md specification', () => {
    expect(MOTION.durations.heroRoll).toBe(700)
    expect(MOTION.durations.chartDraw).toBe(700)
    expect(MOTION.durations.chartDashFade).toBe(300)
    expect(MOTION.durations.listExpand).toBe(300)
    expect(MOTION.durations.listCollapse).toBe(300)
    expect(MOTION.durations.monthFlip).toBe(220)
    expect(MOTION.durations.undoToast).toBe(4000)
    expect(MOTION.durations.reducedFade).toBe(150)
    expect(MOTION.durations.fast).toBe(120)
    expect(MOTION.durations.base).toBe(220)
    expect(MOTION.durations.slow).toBe(380)
  })

  it('defines standard spring dynamics for fluid gesture feedback', () => {
    expect(MOTION.springs.snappy).toBeDefined()
    expect(MOTION.springs.snappy.damping).toBe(24)
    expect(MOTION.springs.snappy.stiffness).toBe(280)

    expect(MOTION.springs.gentle).toBeDefined()
    expect(MOTION.springs.gentle.damping).toBe(20)

    expect(MOTION.springs.bouncy).toBeDefined()
    expect(MOTION.springs.bouncy.damping).toBe(14)

    expect(MOTION.springs.stretch).toBeDefined()
    expect(MOTION.springs.stretch.damping).toBe(18)
    expect(MOTION.springs.stretch.stiffness).toBe(220)
  })

  it('defines required easing functions', () => {
    expect(MOTION.easings.easeOut).toBeDefined()
    expect(MOTION.easings.easeInOut).toBeDefined()
    expect(MOTION.easings.standard).toBeDefined()
    expect(MOTION.easings.decelerate).toBeDefined()
  })

  it('satisfies reduce motion constraints: 150ms simple fade fallback', () => {
    // When reduce motion is active, motions switch to 150ms simple fade
    expect(MOTION.durations.reducedFade).toBe(150)
    expect(MOTION.durations.reducedFade).toBeLessThan(MOTION.durations.heroRoll)
    expect(MOTION.durations.reducedFade).toBeLessThan(MOTION.durations.chartDraw)
  })
})
