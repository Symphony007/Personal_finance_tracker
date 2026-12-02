import { Category, Transaction } from './types';
import { daysInMonth } from '../utils/dates';

function isLivePosted(tx: Transaction): boolean {
  return tx.deletedAt === null && tx.status !== 'pending';
}

/**
 * Returns total spent in minor units (paise) for posted expenses minus posted refunds.
 * Excludes income, transfers, pending, and soft-deleted rows.
 */
export function spentTotal(txs: Transaction[]): number {
  let total = 0;
  for (const tx of txs) {
    if (!isLivePosted(tx)) continue;
    if (tx.type === 'expense') {
      total += tx.amountMinor;
    } else if (tx.type === 'refund') {
      total -= tx.amountMinor;
    }
  }
  return Math.max(0, total);
}

/**
 * Returns total received in minor units (paise) for posted income only.
 */
export function receivedTotal(txs: Transaction[]): number {
  return txs.reduce((sum, tx) => {
    if (isLivePosted(tx) && tx.type === 'income') {
      return sum + tx.amountMinor;
    }
    return sum;
  }, 0);
}

/**
 * Returns an array of daily net expense totals for every day of the given month.
 * Length strictly equals daysInMonth(monthKey).
 */
export function dailyTotals(txs: Transaction[], monthKey: string): number[] {
  const totalDays = daysInMonth(monthKey);
  const totals = new Array<number>(totalDays).fill(0);

  for (const tx of txs) {
    if (!isLivePosted(tx)) continue;
    if (tx.type === 'expense' || tx.type === 'refund') {
      const parts = tx.occurredOn.split('-');
      if (parts.length === 3) {
        const day = parseInt(parts[2], 10);
        if (day >= 1 && day <= totalDays) {
          totals[day - 1] += tx.type === 'expense' ? tx.amountMinor : -tx.amountMinor;
        }
      }
    }
  }

  return totals.map((v) => Math.max(0, v));
}

export interface WeeklyBucket {
  label: string;
  startDay: number;
  endDay: number;
  total: number;
}

/**
 * Splits month into weekly buckets: 1-7, 8-14, 15-21, 22-28, and 29-end (omitted if 28 days).
 */
export function weeklyBuckets(txs: Transaction[], monthKey: string): WeeklyBucket[] {
  const totalDays = daysInMonth(monthKey);
  const buckets: WeeklyBucket[] = [
    { label: '1-7', startDay: 1, endDay: 7, total: 0 },
    { label: '8-14', startDay: 8, endDay: 14, total: 0 },
    { label: '15-21', startDay: 15, endDay: 21, total: 0 },
    { label: '22-28', startDay: 22, endDay: 28, total: 0 },
  ];

  if (totalDays > 28) {
    buckets.push({
      label: `29-${totalDays}`,
      startDay: 29,
      endDay: totalDays,
      total: 0,
    });
  }

  for (const tx of txs) {
    if (!isLivePosted(tx)) continue;
    if (tx.type === 'expense' || tx.type === 'refund') {
      const parts = tx.occurredOn.split('-');
      if (parts.length === 3) {
        const day = parseInt(parts[2], 10);
        const delta = tx.type === 'expense' ? tx.amountMinor : -tx.amountMinor;
        for (const bucket of buckets) {
          if (day >= bucket.startDay && day <= bucket.endDay) {
            bucket.total += delta;
            break;
          }
        }
      }
    }
  }

  for (const b of buckets) {
    if (b.total < 0) b.total = 0;
  }

  return buckets;
}

/**
 * Largest remainder function so integer percentages always sum to exactly 100.
 */
export function percentages(values: number[]): number[] {
  const total = values.reduce((a, b) => a + b, 0);
  if (total === 0) return values.map(() => 0);
  const raw = values.map((v) => (v / total) * 100);
  const floors = raw.map(Math.floor);
  const remaining = 100 - floors.reduce((a, b) => a + b, 0);
  const order = raw
    .map((r, i) => ({ i, frac: r - floors[i] }))
    .sort((a, b) => b.frac - a.frac);
  for (let k = 0; k < remaining; k++) floors[order[k].i] += 1;
  return floors;
}

export interface CategoryBreakdownItem {
  categoryId: string | null;
  name: string;
  colorIndex: number;
  totalMinor: number;
  percent: number;
}

/**
 * Computes expense category breakdown, sorted descending by total.
 * Refunds reduce the referenced expense's category when present in `txs` (or fallback to `tx.categoryId`).
 * Null category is named "Others" using colorIndex 7.
 */
export function categoryBreakdown(
  txs: Transaction[],
  categories: Category[]
): CategoryBreakdownItem[] {
  const catMap = new Map<string, Category>();
  for (const c of categories) {
    catMap.set(c.id, c);
  }

  const txById = new Map<string, Transaction>();
  for (const tx of txs) {
    if (tx.deletedAt === null) {
      txById.set(tx.id, tx);
    }
  }

  const totalsMap = new Map<string | null, number>();

  for (const tx of txs) {
    if (!isLivePosted(tx)) continue;
    if (tx.type === 'expense') {
      const key = tx.categoryId;
      totalsMap.set(key, (totalsMap.get(key) ?? 0) + tx.amountMinor);
    } else if (tx.type === 'refund') {
      let key = tx.categoryId;
      if (tx.refundOfId) {
        const orig = txById.get(tx.refundOfId);
        if (orig && orig.type === 'expense') {
          key = orig.categoryId;
        }
      }
      totalsMap.set(key, (totalsMap.get(key) ?? 0) - tx.amountMinor);
    }
  }

  if (totalsMap.size === 0) {
    return [];
  }

  const items: {
    categoryId: string | null;
    name: string;
    colorIndex: number;
    totalMinor: number;
  }[] = [];

  for (const [catId, totalMinor] of totalsMap.entries()) {
    if (totalMinor <= 0) continue;

    if (catId === null) {
      items.push({
        categoryId: null,
        name: 'Others',
        colorIndex: 7,
        totalMinor,
      });
    } else {
      const cat = catMap.get(catId);
      items.push({
        categoryId: catId,
        name: cat?.name ?? 'Others',
        colorIndex: cat?.colorIndex ?? 7,
        totalMinor,
      });
    }
  }

  if (items.length === 0) {
    return [];
  }

  items.sort((a, b) => b.totalMinor - a.totalMinor);

  const rawTotals = items.map((it) => it.totalMinor);
  const pctList = percentages(rawTotals);

  return items.map((it, idx) => ({
    ...it,
    percent: pctList[idx] ?? 0,
  }));
}

export interface DayGroup {
  date: string;
  items: Transaction[];
  spentMinor: number;
}

/**
 * Groups transactions by date (YYYY-MM-DD), newest day first.
 * Within each day, items are sorted newest first.
 */
export function groupByDay(txs: Transaction[]): DayGroup[] {
  const map = new Map<string, Transaction[]>();

  for (const tx of txs) {
    if (tx.deletedAt !== null) continue;
    const list = map.get(tx.occurredOn);
    if (list) {
      list.push(tx);
    } else {
      map.set(tx.occurredOn, [tx]);
    }
  }

  const groups: DayGroup[] = [];
  const sortedDates = Array.from(map.keys()).sort((a, b) => b.localeCompare(a));

  for (const date of sortedDates) {
    const items = map.get(date)!;
    // Sort items newest first within the day
    items.sort((a, b) => {
      if (a.updatedAt && b.updatedAt) {
        return b.updatedAt.localeCompare(a.updatedAt);
      }
      return b.id.localeCompare(a.id);
    });

    let spent = 0;
    for (const item of items) {
      if (item.status === 'pending') continue;
      if (item.type === 'expense') {
        spent += item.amountMinor;
      } else if (item.type === 'refund') {
        spent -= item.amountMinor;
      }
    }

    groups.push({
      date,
      items,
      spentMinor: Math.max(0, spent),
    });
  }

  return groups;
}

/**
 * Returns percentage delta between current and previous month spending.
 * Null if previous month has 0 spending.
 */
export function monthDeltaPercent(current: number, previous: number): number | null {
  if (previous <= 0) {
    return null;
  }
  return Math.round(((current - previous) / previous) * 100);
}
