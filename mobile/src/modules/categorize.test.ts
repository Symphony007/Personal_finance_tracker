import { describe, it, expect } from 'vitest'
import { guessCategory, learnCategory, normalizeNote } from './categorize'

describe('categorize module', () => {
  it('guesses sensible default categories based on keywords', () => {
    expect(guessCategory('Swiggy dinner')).toBe('Food & Dining')
    expect(guessCategory('Starbucks coffee')).toBe('Food & Dining')
    expect(guessCategory('Uber cab to office')).toBe('Transport')
    expect(guessCategory('Monthly rent')).toBe('Rent & Housing')
    expect(guessCategory('Electricity bill')).toBe('Bills & Utilities')
    expect(guessCategory('Weekly vegetable market')).toBe('Groceries')
    expect(guessCategory('Amazon shopping shoes')).toBe('Shopping')
    expect(guessCategory('Netflix 4K')).toBe('Subscriptions')
    expect(guessCategory('Movie ticket PVR')).toBe('Entertainment')
    expect(guessCategory('Doctor clinic visit')).toBe('Health')
    expect(guessCategory('Unknown payment')).toBe('Other')
    expect(guessCategory('')).toBe('Other')
  })

  it('normalizes notes consistently', () => {
    expect(normalizeNote('  Swiggy   DINNER ')).toBe('swiggy dinner')
  })

  it('prioritizes learned user corrections over default rules', () => {
    // Default guess for "Apple" might be other or grocery
    const learned = learnCategory('Apple', 'Shopping', {})
    expect(guessCategory('Apple', learned)).toBe('Shopping')

    // Override an existing category
    const learnedOverride = learnCategory('coffee with client', 'Bills & Utilities', {})
    expect(guessCategory('Coffee with client', learnedOverride)).toBe('Bills & Utilities')
  })
})
