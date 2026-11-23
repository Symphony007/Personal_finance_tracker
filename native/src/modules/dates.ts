/**
 * Pure local date utilities.
 * Anchored strictly to the device's LOCAL calendar date.
 * Never uses toISOString() for date-only comparisons or strings.
 */

function pad(n: number): string {
  return String(n).padStart(2, '0')
}

/**
 * Returns YYYY-MM-DD for a date using local calendar components.
 */
export function toLocalDateString(d: Date = new Date()): string {
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`
}

/**
 * Returns YYYY-MM for a date using local calendar components.
 */
export function toLocalMonthKey(d: Date = new Date()): string {
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}`
}

/**
 * Returns today's local date string (YYYY-MM-DD).
 */
export function getTodayLocal(now: Date = new Date()): string {
  return toLocalDateString(now)
}

/**
 * Returns yesterday's local date string (YYYY-MM-DD).
 */
export function getYesterdayLocal(now: Date = new Date()): string {
  const y = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1, 12, 0, 0)
  return toLocalDateString(y)
}

/**
 * Parses YYYY-MM-DD into a midday local Date object (avoids DST / midnight edge cases).
 */
export function parseLocalDate(dateStr: string): Date {
  const [year, month, day] = dateStr.split('-').map(Number)
  return new Date(year, month - 1, day, 12, 0, 0)
}

/**
 * Computes calendar days between two dates (d2 - d1).
 */
export function getDaysBetween(d1: string | Date, d2: string | Date): number {
  const date1 =
    typeof d1 === 'string'
      ? parseLocalDate(d1)
      : new Date(d1.getFullYear(), d1.getMonth(), d1.getDate(), 12, 0, 0)
  const date2 =
    typeof d2 === 'string'
      ? parseLocalDate(d2)
      : new Date(d2.getFullYear(), d2.getMonth(), d2.getDate(), 12, 0, 0)
  const diffMs = date2.getTime() - date1.getTime()
  return Math.round(diffMs / (1000 * 60 * 60 * 24))
}

const MONTH_NAMES_SHORT = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
]
const WEEKDAY_NAMES = [
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
]

/**
 * Formats a date string (YYYY-MM-DD) into a friendly string:
 * - "Today" if today
 * - "Yesterday" if yesterday
 * - Weekday name ("Monday", etc.) if within the last 6 days
 * - "21 Nov" / "4 Oct" otherwise (never ISO date!)
 */
export function formatFriendlyDate(dateStr: string, referenceDate: Date = new Date()): string {
  const todayStr = getTodayLocal(referenceDate)
  if (dateStr === todayStr) return 'Today'

  const yesterdayStr = getYesterdayLocal(referenceDate)
  if (dateStr === yesterdayStr) return 'Yesterday'

  const targetDate = parseLocalDate(dateStr)
  const daysDiff = getDaysBetween(dateStr, todayStr)

  if (daysDiff > 1 && daysDiff <= 6) {
    return WEEKDAY_NAMES[targetDate.getDay()]
  }

  const day = targetDate.getDate()
  const month = MONTH_NAMES_SHORT[targetDate.getMonth()]
  const currentYear = referenceDate.getFullYear()
  const targetYear = targetDate.getFullYear()

  if (targetYear !== currentYear) {
    return `${day} ${month} ${targetYear}`
  }
  return `${day} ${month}`
}

/**
 * Deterministically creates a local YYYY-MM-DD relative to a reference date.
 */
export function createRelativeLocalDate(
  monthsAgo: number,
  day: number,
  refDate: Date = new Date()
): string {
  const targetYear = refDate.getFullYear()
  const targetMonthIndex = refDate.getMonth() - monthsAgo
  const d = new Date(targetYear, targetMonthIndex, 1, 12, 0, 0)
  const year = d.getFullYear()
  const month = d.getMonth() + 1
  const daysInMonth = new Date(year, month, 0).getDate()
  const safeDay = Math.min(Math.max(1, day), daysInMonth)
  return `${year}-${pad(month)}-${pad(safeDay)}`
}
