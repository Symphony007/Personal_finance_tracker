import { describe, it, expect } from 'vitest'
import { parsePaise, formatPaise, paiseToInputString } from './money'

describe('money module', () => {
  it('parses fractional and integer rupee strings into exact integer paise', () => {
    expect(parsePaise('1.15')).toBe(115)
    expect(parsePaise('19.99')).toBe(1999)
    expect(parsePaise('1,250.50')).toBe(125050)
    expect(parsePaise('1250.50')).toBe(125050)
    expect(parsePaise('0.05')).toBe(5)
    expect(parsePaise('0.5')).toBe(50)
    expect(parsePaise('500')).toBe(50000)
    expect(parsePaise('₹ 1,250.50')).toBe(125050)
    expect(parsePaise('₹ 500')).toBe(50000)
  })

  it('handles edge cases and invalid inputs safely without NaN or floats', () => {
    expect(parsePaise('')).toBe(0)
    expect(parsePaise('   ')).toBe(0)
    expect(parsePaise('abc')).toBe(0)
    expect(parsePaise('-50')).toBe(0)
    expect(parsePaise(-100)).toBe(0)
    expect(parsePaise(2500)).toBe(2500)
  })

  it('formats paise with rupee symbol and Indian digit grouping (en-IN)', () => {
    // Exact fractional amounts
    expect(formatPaise(115)).toBe('₹1.15')
    expect(formatPaise(1999)).toBe('₹19.99')
    expect(formatPaise(125050)).toBe('₹1,250.50')
    expect(formatPaise(50)).toBe('₹0.50')
    expect(formatPaise(5)).toBe('₹0.05')

    // Whole rupee amounts (no decimals by default)
    expect(formatPaise(50000)).toBe('₹500')
    expect(formatPaise(1400000)).toBe('₹14,000')

    // Force decimals option
    expect(formatPaise(50000, { forceDecimals: true })).toBe('₹500.00')

    // Negative amounts
    expect(formatPaise(-125050)).toBe('-₹1,250.50')
    expect(formatPaise(-50000)).toBe('-₹500')
  })

  it('converts paise to clean input string for editing', () => {
    expect(paiseToInputString(125050)).toBe('1250.50')
    expect(paiseToInputString(50000)).toBe('500')
    expect(paiseToInputString(115)).toBe('1.15')
    expect(paiseToInputString(0)).toBe('')
  })
})
