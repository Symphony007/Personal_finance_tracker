const MONTH_NAMES = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
] as const;

const MONTH_SHORT = [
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
] as const;

const WEEKDAY_SHORT = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'] as const;

const WEEKDAY_FULL = [
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
] as const;

/**
 * Extracts 'YYYY-MM' from Date object or ISO / date string.
 */
export function monthKeyOf(date: Date | string): string {
  if (typeof date === 'string') {
    if (date.length >= 7) {
      return date.slice(0, 7);
    }
    return date;
  }
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  return `${year}-${month}`;
}

/**
 * Adds n months to a 'YYYY-MM' key.
 * e.g. addMonths('2026-01', -1) => '2025-12'
 */
export function addMonths(monthKey: string, n: number): string {
  const [yearStr, monthStr] = monthKey.split('-');
  const y = parseInt(yearStr, 10);
  const m = parseInt(monthStr, 10) - 1; // 0-indexed

  const totalMonths = y * 12 + m + n;
  const newYear = Math.floor(totalMonths / 12);
  const newMonth = (totalMonths % 12) + 1;

  return `${newYear}-${String(newMonth).padStart(2, '0')}`;
}

/**
 * Returns number of days in month for 'YYYY-MM'.
 * Handles leap years correctly (e.g. 2028-02 => 29, 2027-02 => 28).
 */
export function daysInMonth(monthKey: string): number {
  const [yearStr, monthStr] = monthKey.split('-');
  const y = parseInt(yearStr, 10);
  const m = parseInt(monthStr, 10);

  if (m === 2) {
    const isLeap = (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0;
    return isLeap ? 29 : 28;
  }

  if (m === 4 || m === 6 || m === 9 || m === 11) {
    return 30;
  }

  return 31;
}

/**
 * Full month label: e.g. "November 2026"
 */
export function monthLabel(monthKey: string): string {
  const [yearStr, monthStr] = monthKey.split('-');
  const m = parseInt(monthStr, 10);
  const name = MONTH_NAMES[m - 1] ?? '';
  return `${name} ${yearStr}`;
}

/**
 * Full month name without year: e.g. "November", "October"
 */
export function fullMonthName(monthKey: string): string {
  const [, monthStr] = monthKey.split('-');
  const m = parseInt(monthStr, 10);
  return MONTH_NAMES[m - 1] ?? '';
}

/**
 * Short month label: e.g. "Nov"
 */
export function shortMonth(monthKey: string): string {
  const [, monthStr] = monthKey.split('-');
  const m = parseInt(monthStr, 10);
  return MONTH_SHORT[m - 1] ?? '';
}

/**
 * Returns 3-letter weekday name for 'YYYY-MM-DD': e.g. "Thu"
 */
export function weekdayShort(dateStr: string): string {
  const [yearStr, monthStr, dayStr] = dateStr.split('-');
  const y = parseInt(yearStr, 10);
  const m = parseInt(monthStr, 10) - 1;
  const d = parseInt(dayStr, 10);
  const date = new Date(y, m, d);
  return WEEKDAY_SHORT[date.getDay()] ?? '';
}

/**
 * Returns full weekday name for 'YYYY-MM-DD': e.g. "Thursday"
 */
export function weekdayFull(dateStr: string): string {
  const [yearStr, monthStr, dayStr] = dateStr.split('-');
  const y = parseInt(yearStr, 10);
  const m = parseInt(monthStr, 10) - 1;
  const d = parseInt(dayStr, 10);
  const date = new Date(y, m, d);
  return WEEKDAY_FULL[date.getDay()] ?? '';
}

/**
 * Format day label: e.g. "Thu 14 Nov"
 */
export function formatDayLabel(dateStr: string): string {
  const [, monthStr, dayStr] = dateStr.split('-');
  const m = parseInt(monthStr, 10);
  const d = parseInt(dayStr, 10);
  const wd = weekdayShort(dateStr);
  const sm = MONTH_SHORT[m - 1] ?? '';
  return `${wd} ${d} ${sm}`;
}

/**
 * Format full date for detail sheets: e.g. "Thursday, 14 November 2026"
 */
export function formatFullDate(dateStr: string): string {
  const [yearStr, monthStr, dayStr] = dateStr.split('-');
  const m = parseInt(monthStr, 10);
  const d = parseInt(dayStr, 10);
  const wf = weekdayFull(dateStr);
  const ml = MONTH_NAMES[m - 1] ?? '';
  return `${wf}, ${d} ${ml} ${yearStr}`;
}

/**
 * Today's date in local calendar: 'YYYY-MM-DD'
 */
export function todayLocal(): string {
  const now = new Date();
  const y = now.getFullYear();
  const m = String(now.getMonth() + 1).padStart(2, '0');
  const d = String(now.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

/**
 * Compares two 'YYYY-MM' keys: -1 if a < b, 0 if equal, 1 if a > b.
 */
export function compareMonthKeys(a: string, b: string): number {
  if (a < b) return -1;
  if (a > b) return 1;
  return 0;
}
