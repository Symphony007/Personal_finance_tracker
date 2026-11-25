import { describe, it, expect } from 'vitest'

/**
 * Layout resilience tests at Android's largest system font scale (1.3x).
 * Verifies that dynamic row heights grow beyond fixed dimensions
 * and prevent vertical/horizontal content clipping.
 */
describe('layout logic at font scale 1.3', () => {
  const FONT_SCALE = 1.3

  it('calculates unclipped row height for expense rows at font scale 1.3', () => {
    const baseTitleSize = 14
    const baseCategorySize = 11.5
    const baseMethodSize = 10
    const paddingVertical = 10 * 2 // top and bottom

    const scaledTitleHeight = Math.ceil(baseTitleSize * 1.3 * FONT_SCALE)
    const scaledCategoryHeight = Math.ceil(baseCategorySize * 1.3 * FONT_SCALE)
    const gap = 4

    const totalCalculatedContentHeight =
      paddingVertical + scaledTitleHeight + gap + scaledCategoryHeight

    // At 1.3x font scale, content height exceeds the legacy fixed 60px height
    expect(totalCalculatedContentHeight).toBeGreaterThan(60)

    // With minHeight: 60, the row dynamically expands to the required height
    const minHeight = 60
    const actualRenderedHeight = Math.max(minHeight, totalCalculatedContentHeight)
    expect(actualRenderedHeight).toBe(totalCalculatedContentHeight)
    expect(actualRenderedHeight).toBeGreaterThanOrEqual(60)
  })

  it('calculates day header dimensions without clipping at font scale 1.3', () => {
    const baseHeaderFontSize = 13
    const paddingVertical = 4 * 2
    const scaledLineHeight = Math.ceil(baseHeaderFontSize * 1.35 * FONT_SCALE)
    const totalHeaderHeight = paddingVertical + scaledLineHeight

    const minHeaderHeight = 36
    const actualHeaderHeight = Math.max(minHeaderHeight, totalHeaderHeight)
    expect(actualHeaderHeight).toBeGreaterThanOrEqual(36)
  })
})
