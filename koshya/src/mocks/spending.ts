import { Account, Category, Transaction } from '../domain/types';
import {
  todayLocal,
  monthKeyOf,
  addMonths,
  daysInMonth,
  compareMonthKeys,
} from '../utils/dates';

/**
 * Dev-only flag for stress testing list performance.
 * When true, generates ~2,000 extra transactions for the active month.
 */
export const STRESS_TEST = false;

// Seeded Mulberry32 PRNG for deterministic data generation
function mulberry32(seed: number) {
  return function () {
    let t = (seed += 0x6d2b79f5);
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function stringToSeed(str: string): number {
  let hash = 0;
  for (let i = 0; i < str.length; i++) {
    hash = (hash << 5) - hash + str.charCodeAt(i);
    hash |= 0;
  }
  return hash;
}

export const MOCK_ACCOUNTS: Account[] = [
  { id: 'acc-bank', name: 'Bank and UPI', kind: 'bank', currency: 'INR' },
  { id: 'acc-cash', name: 'Cash', kind: 'cash', currency: 'INR' },
];

export const MOCK_CATEGORIES: Category[] = [
  { id: 'cat-food', name: 'Food and Dining', colorIndex: 0 },
  { id: 'cat-groceries', name: 'Groceries', colorIndex: 1 },
  { id: 'cat-transport', name: 'Transport', colorIndex: 2 },
  { id: 'cat-cafes', name: 'Cafes', colorIndex: 3 },
  { id: 'cat-shopping', name: 'Shopping', colorIndex: 4 },
  { id: 'cat-utilities', name: 'Utilities', colorIndex: 5 },
  { id: 'cat-entertainment', name: 'Entertainment', colorIndex: 6 },
  { id: 'cat-health', name: 'Health', colorIndex: 7 },
  { id: 'cat-rent', name: 'Rent', colorIndex: 0 },
  { id: 'cat-income', name: 'Income', colorIndex: 2 },
];

export function getMockAccounts(): Account[] {
  return MOCK_ACCOUNTS;
}

export function getMockCategories(): Category[] {
  return MOCK_CATEGORIES;
}

export function getEarliestMonthKey(): string {
  const currentMonth = monthKeyOf(todayLocal());
  return addMonths(currentMonth, -6);
}

interface MerchantTemplate {
  note: string | null;
  categoryId: string | null;
  baseAmount: number;
  variance: number;
  method: 'upi' | 'cash';
  type: 'expense' | 'income' | 'transfer';
}

const TEMPLATES: MerchantTemplate[] = [
  { note: 'Swiggy', categoryId: 'cat-food', baseAmount: 38000, variance: 25000, method: 'upi', type: 'expense' },
  { note: 'Zomato', categoryId: 'cat-food', baseAmount: 45000, variance: 30000, method: 'upi', type: 'expense' },
  { note: 'Zepto', categoryId: 'cat-groceries', baseAmount: 65000, variance: 40000, method: 'upi', type: 'expense' },
  { note: 'Blinkit', categoryId: 'cat-groceries', baseAmount: 52000, variance: 35000, method: 'upi', type: 'expense' },
  { note: 'Uber', categoryId: 'cat-transport', baseAmount: 28000, variance: 22000, method: 'upi', type: 'expense' },
  { note: 'Ola Cabs', categoryId: 'cat-transport', baseAmount: 24000, variance: 18000, method: 'upi', type: 'expense' },
  { note: 'Metro Smart Card', categoryId: 'cat-transport', baseAmount: 40000, variance: 0, method: 'upi', type: 'expense' },
  { note: 'Petrol pump', categoryId: 'cat-transport', baseAmount: 150000, variance: 50000, method: 'cash', type: 'expense' },
  { note: 'Blue Tokai Coffee', categoryId: 'cat-cafes', baseAmount: 32000, variance: 12000, method: 'cash', type: 'expense' },
  { note: 'Third Wave Coffee', categoryId: 'cat-cafes', baseAmount: 36000, variance: 15000, method: 'upi', type: 'expense' },
  { note: 'Amazon India', categoryId: 'cat-shopping', baseAmount: 189900, variance: 150000, method: 'upi', type: 'expense' },
  { note: 'Myntra Fashion', categoryId: 'cat-shopping', baseAmount: 145000, variance: 80000, method: 'upi', type: 'expense' },
  { note: 'Electricity Bill', categoryId: 'cat-utilities', baseAmount: 220000, variance: 60000, method: 'upi', type: 'expense' },
  { note: 'Airtel Broadband', categoryId: 'cat-utilities', baseAmount: 117900, variance: 0, method: 'upi', type: 'expense' },
  { note: 'Jio Mobile Recharge', categoryId: 'cat-utilities', baseAmount: 34900, variance: 0, method: 'upi', type: 'expense' },
  { note: 'Netflix Subscription', categoryId: 'cat-entertainment', baseAmount: 64900, variance: 0, method: 'upi', type: 'expense' },
  { note: 'Spotify Premium', categoryId: 'cat-entertainment', baseAmount: 11900, variance: 0, method: 'upi', type: 'expense' },
  { note: 'Apollo Pharmacy', categoryId: 'cat-health', baseAmount: 48000, variance: 35000, method: 'cash', type: 'expense' },
];

/**
 * Cache generated monthly transactions for performance and stable reference identity.
 */
const monthCache: Record<string, Transaction[]> = {};

export function getMockTransactionsByMonth(monthKey: string): Transaction[] {
  if (monthCache[monthKey]) {
    return monthCache[monthKey];
  }

  const today = todayLocal();
  const currentMonthKey = monthKeyOf(today);

  // Month bounds check:
  // Earliest is 6 months ago. Month 4 months ago is intentionally empty.
  const earliestMonth = addMonths(currentMonthKey, -6);
  const emptyMonth = addMonths(currentMonthKey, -4);

  if (compareMonthKeys(monthKey, earliestMonth) < 0) {
    return [];
  }
  if (compareMonthKeys(monthKey, currentMonthKey) > 0) {
    return [];
  }
  if (monthKey === emptyMonth) {
    // Intentionally empty month to test zero-state
    monthCache[monthKey] = [];
    return [];
  }

  const isCurrentMonth = monthKey === currentMonthKey;
  const currentDay = isCurrentMonth ? parseInt(today.split('-')[2], 10) : daysInMonth(monthKey);
  const totalDaysInMonth = daysInMonth(monthKey);
  const maxDay = Math.min(currentDay, totalDaysInMonth);

  const rand = mulberry32(stringToSeed(monthKey));
  const txs: Transaction[] = [];

  // 1. House Rent on the 1st
  if (maxDay >= 1) {
    txs.push({
      id: `${monthKey}-rent-1`,
      type: 'expense',
      amountMinor: 2800000, // ₹28,000
      currency: 'INR',
      occurredOn: `${monthKey}-01`,
      accountId: 'acc-bank',
      categoryId: 'cat-rent',
      note: 'House Rent',
      method: 'upi',
      updatedAt: `${monthKey}-01T09:00:00Z`,
    });
  }

  // 2. Salary / Income early in the month (on the 1st or 2nd)
  if (maxDay >= 2) {
    txs.push({
      id: `${monthKey}-income-1`,
      type: 'income',
      amountMinor: 14500000, // ₹1,45,000
      currency: 'INR',
      occurredOn: `${monthKey}-02`,
      accountId: 'acc-bank',
      categoryId: 'cat-income',
      note: 'Salary Credit - Acct 4092',
      method: 'upi',
      updatedAt: `${monthKey}-02T10:00:00Z`,
    });
  }

  // 3. One Transfer from Bank to Cash (must NOT count towards spending)
  if (maxDay >= 5) {
    txs.push({
      id: `${monthKey}-transfer-1`,
      type: 'transfer',
      amountMinor: 500000, // ₹5,000
      currency: 'INR',
      occurredOn: `${monthKey}-05`,
      accountId: 'acc-bank',
      toAccountId: 'acc-cash',
      categoryId: null,
      note: 'ATM withdrawal',
      method: 'cash',
      updatedAt: `${monthKey}-05T14:30:00Z`,
    });
  }

  // 4. Edge cases placed in specific months:
  // - Very large single-day spend (~₹24,999)
  // - Long note (about 90 characters)
  // - Entries with no note (categoryId: null => Others)
  if (monthKey === currentMonthKey || monthKey === addMonths(currentMonthKey, -1)) {
    const edgeDay = Math.min(maxDay, 8);
    const dayStr = String(edgeDay).padStart(2, '0');

    // Very large single-day spend
    txs.push({
      id: `${monthKey}-edge-large`,
      type: 'expense',
      amountMinor: 2499900, // ₹24,999
      currency: 'INR',
      occurredOn: `${monthKey}-${dayStr}`,
      accountId: 'acc-bank',
      categoryId: 'cat-shopping',
      note: 'Sony WH-1000XM5 Noise Canceling Headphones',
      method: 'upi',
      updatedAt: `${monthKey}-${dayStr}T16:20:00Z`,
    });

    // Very long note (about 90 characters)
    txs.push({
      id: `${monthKey}-edge-long-note`,
      type: 'expense',
      amountMinor: 485000, // ₹4,850
      currency: 'INR',
      occurredOn: `${monthKey}-${dayStr}`,
      accountId: 'acc-bank',
      categoryId: 'cat-food',
      note: 'Team dinner at Burma Burma celebrating successful launch of personal finance tracker app',
      method: 'upi',
      updatedAt: `${monthKey}-${dayStr}T21:45:00Z`,
    });
  }

  // 3 entries with no note and categoryId: null (Others)
  const noNoteDays = [
    Math.min(maxDay, 3),
    Math.min(maxDay, 7),
    Math.min(maxDay, 12),
  ];
  noNoteDays.forEach((d, idx) => {
    const dayStr = String(d).padStart(2, '0');
    txs.push({
      id: `${monthKey}-nonote-${idx}`,
      type: 'expense',
      amountMinor: 15000 + idx * 12000,
      currency: 'INR',
      occurredOn: `${monthKey}-${dayStr}`,
      accountId: idx % 2 === 0 ? 'acc-cash' : 'acc-bank',
      categoryId: null, // Others
      note: null,
      method: idx % 2 === 0 ? 'cash' : 'upi',
      updatedAt: `${monthKey}-${dayStr}T12:00:00Z`,
    });
  });

  // 5. Fill remaining days with realistic transactions (leaving several zero-spend days)
  // Target: roughly 25-40 transactions per full month
  for (let day = 1; day <= maxDay; day++) {
    // Leave days ending in 4 or 9 as zero-spend days (unless already filled by rent or edge items)
    if (day % 7 === 4) {
      continue; // zero-spend day
    }

    const dayStr = String(day).padStart(2, '0');
    const dateStr = `${monthKey}-${dayStr}`;

    // 1 to 2 transactions on active days
    const countOnDay = Math.floor(rand() * 2) + 1;
    for (let c = 0; c < countOnDay; c++) {
      const template = TEMPLATES[Math.floor(rand() * TEMPLATES.length)];
      const varianceAmount = template.variance > 0 ? Math.floor(rand() * template.variance) : 0;
      const amount = template.baseAmount + varianceAmount;

      txs.push({
        id: `${monthKey}-${day}-${c}`,
        type: 'expense',
        amountMinor: amount,
        currency: 'INR',
        occurredOn: dateStr,
        accountId: template.method === 'cash' ? 'acc-cash' : 'acc-bank',
        categoryId: template.categoryId,
        note: template.note,
        method: template.method,
        updatedAt: `${dateStr}T${String(10 + c * 4).padStart(2, '0')}:00:00Z`,
      });
    }
  }

  // 6. Stress test if enabled (~2,000 extra transactions)
  if (STRESS_TEST) {
    for (let i = 0; i < 2000; i++) {
      const day = Math.floor(rand() * maxDay) + 1;
      const dayStr = String(day).padStart(2, '0');
      const dateStr = `${monthKey}-${dayStr}`;
      const template = TEMPLATES[i % TEMPLATES.length];

      txs.push({
        id: `${monthKey}-stress-${i}`,
        type: 'expense',
        amountMinor: template.baseAmount + (i % 10) * 1000,
        currency: 'INR',
        occurredOn: dateStr,
        accountId: 'acc-bank',
        categoryId: template.categoryId,
        note: `Stress Item ${i}: ${template.note}`,
        method: 'upi',
        updatedAt: `${dateStr}T12:00:00Z`,
      });
    }
  }

  // Sort descending by date, then by id
  txs.sort((a, b) => {
    if (a.occurredOn !== b.occurredOn) {
      return b.occurredOn.localeCompare(a.occurredOn);
    }
    return b.id.localeCompare(a.id);
  });

  monthCache[monthKey] = txs;
  return txs;
}
