/**
 * Money module: Integer paise representation and formatting.
 * Never uses floating-point arithmetic for monetary calculations.
 * 1 Rupee = 100 Paise.
 */

/**
 * Parses user input string (e.g. "1,250.50", "1.15", "19.99", "₹ 500") into integer paise.
 * Safely parses integer rupees and decimal paise without float precision loss.
 */
export function parsePaise(input: string | number): number {
  if (typeof input === 'number') {
    if (!Number.isFinite(input) || input <= 0) return 0
    return Math.round(input)
  }

  if (!input || typeof input !== 'string') return 0

  // Strip currency symbol, commas, and excess whitespace
  const clean = input.replace(/[₹,\s]/g, '').trim()
  if (!clean) return 0

  // Disallow negative values
  if (clean.startsWith('-')) return 0

  // Validate format: digits with optional decimal point and up to 2 decimal digits
  if (!/^\d+(\.\d{0,2})?$/.test(clean)) {
    // If invalid format or non-numeric, return 0
    return 0
  }

  const parts = clean.split('.')
  const rupeesPart = parts[0] ? parseInt(parts[0], 10) : 0
  if (isNaN(rupeesPart)) return 0

  let paisePart = 0
  if (parts.length > 1 && parts[1]) {
    // Pad to 2 digits: "5" -> "50", "05" -> "05", "99" -> "99"
    const padded = parts[1].padEnd(2, '0').slice(0, 2)
    paisePart = parseInt(padded, 10)
    if (isNaN(paisePart)) paisePart = 0
  }

  const totalPaise = rupeesPart * 100 + paisePart
  return totalPaise >= 0 ? totalPaise : 0
}

export interface FormatPaiseOptions {
  forceDecimals?: boolean
  includeSymbol?: boolean
  showSign?: boolean
}

/**
 * Formats integer paise into Indian Rupee format with Indian digit grouping (en-IN).
 * e.g. 125050 -> "₹1,250.50", 115 -> "₹1.15", 50000 -> "₹500".
 */
export function formatPaise(paise: number, options: FormatPaiseOptions = {}): string {
  const { forceDecimals = false, includeSymbol = true, showSign = false } = options

  if (!Number.isFinite(paise)) return includeSymbol ? '₹0' : '0'

  const isNegative = paise < 0
  const absPaise = Math.abs(Math.round(paise))
  const rupees = Math.floor(absPaise / 100)
  const remainderPaise = absPaise % 100

  const formattedRupees = rupees.toLocaleString('en-IN')
  const hasFraction = remainderPaise !== 0 || forceDecimals

  const formattedFraction = hasFraction ? `.${remainderPaise.toString().padStart(2, '0')}` : ''
  const symbol = includeSymbol ? '₹' : ''
  const sign = isNegative ? '-' : showSign && paise > 0 ? '+' : ''

  return `${sign}${symbol}${formattedRupees}${formattedFraction}`
}

/**
 * Converts integer paise into a plain decimal string suitable for form inputs.
 * e.g. 125050 -> "1250.50", 50000 -> "500", 115 -> "1.15".
 */
export function paiseToInputString(paise: number): string {
  if (!paise || paise <= 0) return ''
  const rupees = Math.floor(paise / 100)
  const remainder = paise % 100
  if (remainder === 0) return rupees.toString()
  return `${rupees}.${remainder.toString().padStart(2, '0')}`
}
