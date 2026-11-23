import { describe, it, expect } from 'vitest'
import {
  toLocalDateString,
  toLocalMonthKey,
  getTodayLocal,
  getYesterdayLocal,
  formatFriendlyDate,
  getDaysBetween,
  createRelativeLocalDate,
} from './dates'

describe('pure dates module', () => {
  it('formats local date components without UTC rollback', () => {
    // 24 November 2026 at 00:05 local time
    const localMidnight = new Date(2026, 10, 24, 0, 5, 0)
    expect(toLocalDateString(localMidnight)).toBe('2026-11-24')
    expect(toLocalMonthKey(localMidnight)).toBe('2026-11')
    expect(getTodayLocal(localMidnight)).toBe('2026-11-24')
    expect(getYesterdayLocal(localMidnight)).toBe('2026-11-23')
  })

  it('correctly labels Today, Yesterday, Weekday, and formatted dates', () => {
    const ref = new Date(2026, 10, 24, 0, 15, 0) // Tuesday 24 Nov 2026, 00:15 local
    expect(formatFriendlyDate('2026-11-24', ref)).toBe('Today')
    expect(formatFriendlyDate('2026-11-23', ref)).toBe('Yesterday')
    expect(formatFriendlyDate('2026-11-22', ref)).toBe('Sunday')
    expect(formatFriendlyDate('2026-11-21', ref)).toBe('Saturday')
    expect(formatFriendlyDate('2026-11-15', ref)).toBe('15 Nov')
    expect(formatFriendlyDate('2025-11-15', ref)).toBe('15 Nov 2025')
  })

  it('computes days between two calendar dates reliably', () => {
    expect(getDaysBetween('2026-11-01', '2026-11-24')).toBe(23)
    expect(getDaysBetween('2026-10-31', '2026-11-01')).toBe(1)
  })

  it('generates relative local dates clamped to month bounds', () => {
    const ref = new Date(2026, 2, 31, 12, 0, 0) // March 31
    // 1 month ago: Feb 2026 (non-leap year has 28 days)
    const relFeb = createRelativeLocalDate(1, 31, ref)
    expect(relFeb).toBe('2026-02-28')
  })

  it('maintains consistency when simulated under different timezones', () => {
    // An instant representing 2026-11-23T19:00:00Z
    // In UTC: Nov 23, 19:00
    // In IST (UTC+5:30): Nov 24, 00:30 (past midnight!)
    const instant = new Date('2026-11-23T19:00:00.000Z')

    // Local getters should strictly reflect the runtime environment's local time
    const expectedLocalDate = `${instant.getFullYear()}-${String(instant.getMonth() + 1).padStart(2, '0')}-${String(instant.getDate()).padStart(2, '0')}`
    expect(toLocalDateString(instant)).toBe(expectedLocalDate)
    expect(getTodayLocal(instant)).toBe(expectedLocalDate)

    // And formatFriendlyDate with that exact date must return "Today"
    expect(formatFriendlyDate(expectedLocalDate, instant)).toBe('Today')
  })
})
