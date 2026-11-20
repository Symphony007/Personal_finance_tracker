/**
 * Formatting and helper utilities for Fintrack
 */

export function formatMoney(amountMinor: number, currency: string = 'INR'): string {
  const isNegative = amountMinor < 0
  const absMinor = Math.abs(amountMinor)
  const units = (absMinor / 100).toFixed(2)

  // Split into integer and fractional parts
  const [intPart, decPart] = units.split('.')

  // Format integer with Indian numbering system (thousands, then lakhs, crores)
  // e.g. 12,34,567.89
  let lastThree = intPart.slice(-3)
  const otherNumbers = intPart.slice(0, -3)
  if (otherNumbers !== '') {
    lastThree = ',' + lastThree
  }
  const formattedInt = otherNumbers.replace(/\B(?=(\d{2})+(?!\d))/g, ',') + lastThree

  const symbol = currency === 'INR' ? '₹' : currency + ' '
  const sign = isNegative ? '-' : ''
  return `${sign}${symbol}${formattedInt}.${decPart}`
}

export function formatMoneyShort(amountMinor: number, currency: string = 'INR'): string {
  const units = amountMinor / 100
  const symbol = currency === 'INR' ? '₹' : currency + ' '
  if (units >= 100000) {
    return `${symbol}${(units / 100000).toFixed(1)}L`
  }
  if (units >= 1000) {
    return `${symbol}${(units / 1000).toFixed(1)}k`
  }
  return `${symbol}${units.toFixed(0)}`
}

export function formatComparison(currentMinor: number, prevMinor: number, prevMonthName: string): string {
  if (prevMinor === 0) {
    return `First month of tracking`
  }
  const diff = currentMinor - prevMinor
  const absDiff = Math.abs(diff)
  const formattedDiff = formatMoney(absDiff).replace('.00', '')

  if (diff < 0) {
    return `${formattedDiff} less than ${prevMonthName}`
  } else if (diff > 0) {
    return `${formattedDiff} more than ${prevMonthName}`
  } else {
    return `Same spending as ${prevMonthName}`
  }
}

export function formatDateGroup(dateStr: string): string {
  // dateStr is like "2026-11-20" or "2026-11-20T10:00:00Z"
  const parsed = new Date(dateStr)
  const today = new Date()
  const yesterday = new Date()
  yesterday.setDate(today.getDate() - 1)

  const isToday =
    parsed.getFullYear() === today.getFullYear() &&
    parsed.getMonth() === today.getMonth() &&
    parsed.getDate() === today.getDate()

  const isYesterday =
    parsed.getFullYear() === yesterday.getFullYear() &&
    parsed.getMonth() === yesterday.getMonth() &&
    parsed.getDate() === yesterday.getDate()

  if (isToday) return 'Today'
  if (isYesterday) return 'Yesterday'

  return parsed.toLocaleDateString('en-GB', {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
  })
}

// 8 muted, low-saturation hues of uniform lightness for category dots
export const CATEGORY_DOT_COLORS = [
  '#6B7C85', // slate blue-grey
  '#6E8268', // moss sage
  '#8C7864', // warm clay
  '#7D728A', // muted lavender
  '#8A726C', // dusky terra
  '#5F827E', // deep teal
  '#6D6B82', // dusk purple
  '#788475', // olive grey
]

export function getCategoryColor(categoryId: string | null | undefined): string {
  if (!categoryId) return '#8E8E93' // Neutral grey for uncategorized
  let hash = 0
  for (let i = 0; i < categoryId.length; i++) {
    hash = (hash << 5) - hash + categoryId.charCodeAt(i)
    hash |= 0
  }
  const index = Math.abs(hash) % CATEGORY_DOT_COLORS.length
  return CATEGORY_DOT_COLORS[index]
}
