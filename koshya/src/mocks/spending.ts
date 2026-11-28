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

interface EverydayMerchant {
  note: string;
  categoryId: string;
  minMinor: number;
  maxMinor: number;
  method: 'upi' | 'cash';
}

const EVERYDAY_MERCHANTS: EverydayMerchant[] = [
  // Food & Dining (lower amounts)
  { note: 'Swiggy', categoryId: 'cat-food', minMinor: 18000, maxMinor: 48000, method: 'upi' },
  { note: 'Zomato', categoryId: 'cat-food', minMinor: 22000, maxMinor: 55000, method: 'upi' },
  { note: 'Haldiram\'s', categoryId: 'cat-food', minMinor: 16000, maxMinor: 38000, method: 'upi' },
  { note: 'Chai Point', categoryId: 'cat-food', minMinor: 9000, maxMinor: 22000, method: 'upi' },

  // Groceries
  { note: 'Zepto', categoryId: 'cat-groceries', minMinor: 14000, maxMinor: 65000, method: 'upi' },
  { note: 'Blinkit', categoryId: 'cat-groceries', minMinor: 18000, maxMinor: 75000, method: 'upi' },
  { note: 'Local Kirana', categoryId: 'cat-groceries', minMinor: 6000, maxMinor: 35000, method: 'cash' },

  // Transport
  { note: 'Uber', categoryId: 'cat-transport', minMinor: 12000, maxMinor: 45000, method: 'upi' },
  { note: 'Ola Cabs', categoryId: 'cat-transport', minMinor: 14000, maxMinor: 42000, method: 'upi' },
  { note: 'Metro Smart Card', categoryId: 'cat-transport', minMinor: 20000, maxMinor: 40000, method: 'upi' },
  { note: 'Auto rickshaw', categoryId: 'cat-transport', minMinor: 4000, maxMinor: 15000, method: 'cash' },
  { note: 'Petrol pump', categoryId: 'cat-transport', minMinor: 50000, maxMinor: 120000, method: 'cash' },

  // Cafes
  { note: 'Blue Tokai Coffee', categoryId: 'cat-cafes', minMinor: 22000, maxMinor: 48000, method: 'cash' },
  { note: 'Third Wave Coffee', categoryId: 'cat-cafes', minMinor: 24000, maxMinor: 52000, method: 'upi' },
  { note: 'Chaayos', categoryId: 'cat-cafes', minMinor: 13000, maxMinor: 28000, method: 'upi' },

  // Shopping (everyday smaller items)
  { note: 'Amazon India', categoryId: 'cat-shopping', minMinor: 35000, maxMinor: 140000, method: 'upi' },
  { note: 'Myntra Fashion', categoryId: 'cat-shopping', minMinor: 49900, maxMinor: 129900, method: 'upi' },

  // Utilities
  { note: 'Jio Mobile Recharge', categoryId: 'cat-utilities', minMinor: 29900, maxMinor: 39900, method: 'upi' },
  { note: 'Electricity Bill', categoryId: 'cat-utilities', minMinor: 110000, maxMinor: 185000, method: 'upi' },

  // Health
  { note: 'Apollo Pharmacy', categoryId: 'cat-health', minMinor: 8500, maxMinor: 45000, method: 'cash' },
];

const HIGH_SPEND_ITEMS = [
  { note: 'Weekend dinner with friends', categoryId: 'cat-food', minMinor: 320000, maxMinor: 385000, method: 'upi' as const },
  { note: 'Monthly supermarket bulk run', categoryId: 'cat-groceries', minMinor: 310000, maxMinor: 395000, method: 'upi' as const },
  { note: 'Health clinic checkup & tests', categoryId: 'cat-health', minMinor: 300000, maxMinor: 360000, method: 'upi' as const },
  { note: 'Home appliance repair & spares', categoryId: 'cat-utilities', minMinor: 320000, maxMinor: 375000, method: 'cash' as const },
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

  // 7 months in total: 0, -1, -2, -3, -4 (empty), -5, -6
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

  // 1. Rent (₹28,000) happens on the 1st of EVERY month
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
      deletedAt: null,
      updatedAt: `${monthKey}-01T09:00:00Z`,
    });
  }

  // 2. Salary credit on the 2nd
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
      deletedAt: null,
      updatedAt: `${monthKey}-02T10:00:00Z`,
    });
  }

  // Distinct month keys across the 7-month window:
  const m1 = addMonths(currentMonthKey, -1);
  const m2 = addMonths(currentMonthKey, -2);
  const m3 = addMonths(currentMonthKey, -3);

  // 3. Large one-off purchases happen in ONLY 2 of the 7 months, and on different days:
  // Month -1 on Day 14: ₹24,999 Sony Headphones
  if (monthKey === m1 && maxDay >= 14) {
    txs.push({
      id: `${monthKey}-large-oneoff-1`,
      type: 'expense',
      amountMinor: 2499900, // ₹24,999
      currency: 'INR',
      occurredOn: `${monthKey}-14`,
      accountId: 'acc-bank',
      categoryId: 'cat-shopping',
      note: 'Sony WH-1000XM5 Noise Canceling Headphones',
      method: 'upi',
      deletedAt: null,
      updatedAt: `${monthKey}-14T16:20:00Z`,
    });
  }

  // Month -3 on Day 8: ₹12,499 IKEA Study Desk & Chair
  if (monthKey === m3 && maxDay >= 8) {
    txs.push({
      id: `${monthKey}-large-oneoff-2`,
      type: 'expense',
      amountMinor: 1249900, // ₹12,499
      currency: 'INR',
      occurredOn: `${monthKey}-08`,
      accountId: 'acc-bank',
      categoryId: 'cat-shopping',
      note: 'IKEA Bekant Study Desk and Ergonomic Chair',
      method: 'upi',
      deletedAt: null,
      updatedAt: `${monthKey}-08T15:10:00Z`,
    });
  }

  // 4. Edge cases appearing ONLY ONCE across the entire 7-month dataset:
  // Transfer (₹5,000): Month -1 on Day 5
  if (monthKey === m1 && maxDay >= 5) {
    txs.push({
      id: `${monthKey}-transfer-single`,
      type: 'transfer',
      amountMinor: 500000, // ₹5,000
      currency: 'INR',
      occurredOn: `${monthKey}-05`,
      accountId: 'acc-bank',
      toAccountId: 'acc-cash',
      categoryId: null,
      note: 'ATM cash withdrawal',
      method: 'cash',
      deletedAt: null,
      updatedAt: `${monthKey}-05T14:30:00Z`,
    });
  }

  // Long-note entry (~90 characters): Month -1 on Day 18
  if (monthKey === m1 && maxDay >= 18) {
    txs.push({
      id: `${monthKey}-longnote-single`,
      type: 'expense',
      amountMinor: 485000, // ₹4,850
      currency: 'INR',
      occurredOn: `${monthKey}-18`,
      accountId: 'acc-bank',
      categoryId: 'cat-food',
      note: 'Team dinner at Burma Burma celebrating successful launch of personal finance tracker app',
      method: 'upi',
      deletedAt: null,
      updatedAt: `${monthKey}-18T21:45:00Z`,
    });
  }

  // No-note entry (single occurrence, categoryId: null): Month -2 on Day 11
  if (monthKey === m2 && maxDay >= 11) {
    txs.push({
      id: `${monthKey}-nonote-single`,
      type: 'expense',
      amountMinor: 35000, // ₹350
      currency: 'INR',
      occurredOn: `${monthKey}-11`,
      accountId: 'acc-bank',
      categoryId: null, // Others
      note: null,
      method: 'upi',
      deletedAt: null,
      updatedAt: `${monthKey}-11T12:00:00Z`,
    });
  }

  // 5. Select 1 to 2 high-spend days per month (~₹3,000 to ~₹4,000)
  const highSpendDays = new Set<number>();
  const numHighDays = Math.floor(rand() * 2) + 1; // 1 or 2 days
  for (let h = 0; h < numHighDays; h++) {
    // Pick day between 3 and totalDaysInMonth
    const chosenDay = (Math.floor(rand() * (totalDaysInMonth - 4)) + 3);
    highSpendDays.add(chosenDay);
  }

  // 6. Generate daily spending across the month
  for (let day = 1; day <= maxDay; day++) {
    const dayStr = String(day).padStart(2, '0');
    const dateStr = `${monthKey}-${dayStr}`;

    // Skip rent day from extra zero-spend rules
    if (day === 1) {
      // Day 1 has rent. We can optionally add one small morning coffee
      if (rand() > 0.6) {
        txs.push({
          id: `${monthKey}-01-coffee`,
          type: 'expense',
          amountMinor: 18000,
          currency: 'INR',
          occurredOn: dateStr,
          accountId: 'acc-bank',
          categoryId: 'cat-cafes',
          note: 'Blue Tokai Coffee',
          method: 'upi',
          deletedAt: null,
      updatedAt: `${dateStr}T08:30:00Z`,
        });
      }
      continue;
    }

    // High spend day: generate ~₹3,000 to ~₹4,000
    if (highSpendDays.has(day)) {
      const template = HIGH_SPEND_ITEMS[Math.floor(rand() * HIGH_SPEND_ITEMS.length)];
      const spread = template.maxMinor - template.minMinor;
      const amount = template.minMinor + Math.floor(rand() * spread);

      txs.push({
        id: `${monthKey}-${dayStr}-high`,
        type: 'expense',
        amountMinor: amount,
        currency: 'INR',
        occurredOn: dateStr,
        accountId: template.method === 'cash' ? 'acc-cash' : 'acc-bank',
        categoryId: template.categoryId,
        note: template.note,
        method: template.method,
        deletedAt: null,
      updatedAt: `${dateStr}T19:30:00Z`,
      });
      continue;
    }

    // Check if this day is a zero-spend day (~20% of days)
    // Avoid marking days with single one-off edge items as 0-spend
    const isSpecialDay =
      (monthKey === m1 && (day === 14 || day === 5 || day === 18)) ||
      (monthKey === m3 && day === 8) ||
      (monthKey === m2 && day === 11);

    if (!isSpecialDay && rand() < 0.22) {
      // 0 spend day
      continue;
    }

    // Day of the week check (UTC)
    const dateObj = new Date(`${dateStr}T12:00:00Z`);
    const dayOfWeek = dateObj.getUTCDay();
    const isWeekend = dayOfWeek === 0 || dayOfWeek === 6;

    // Daily spend skewed towards lower amounts (0 to ~2,500 INR)
    // Higher spend on weekends
    // Using power curve (rand() * rand()) strongly skews towards lower numbers
    const skew = rand() * rand();
    let dailyTargetMinor: number;
    if (isWeekend) {
      // Weekend: ~₹400 to ~₹2,500
      dailyTargetMinor = 40000 + Math.floor(skew * 210000);
    } else {
      // Weekday: ~₹100 to ~₹1,800
      dailyTargetMinor = 10000 + Math.floor(skew * 170000);
    }

    // Distribute into 1 or 2 transactions
    const count = (dailyTargetMinor > 120000 && rand() > 0.4) ? 2 : 1;
    if (count === 1) {
      const merchant = EVERYDAY_MERCHANTS[Math.floor(rand() * EVERYDAY_MERCHANTS.length)];
      txs.push({
        id: `${monthKey}-${dayStr}-0`,
        type: 'expense',
        amountMinor: dailyTargetMinor,
        currency: 'INR',
        occurredOn: dateStr,
        accountId: merchant.method === 'cash' ? 'acc-cash' : 'acc-bank',
        categoryId: merchant.categoryId,
        note: merchant.note,
        method: merchant.method,
        deletedAt: null,
      updatedAt: `${dateStr}T13:15:00Z`,
      });
    } else {
      const split1 = Math.floor(dailyTargetMinor * (0.4 + rand() * 0.2));
      const split2 = dailyTargetMinor - split1;
      const m1Template = EVERYDAY_MERCHANTS[Math.floor(rand() * EVERYDAY_MERCHANTS.length)];
      const m2Template = EVERYDAY_MERCHANTS[Math.floor(rand() * EVERYDAY_MERCHANTS.length)];

      txs.push({
        id: `${monthKey}-${dayStr}-0`,
        type: 'expense',
        amountMinor: split1,
        currency: 'INR',
        occurredOn: dateStr,
        accountId: m1Template.method === 'cash' ? 'acc-cash' : 'acc-bank',
        categoryId: m1Template.categoryId,
        note: m1Template.note,
        method: m1Template.method,
        deletedAt: null,
      updatedAt: `${dateStr}T11:30:00Z`,
      });

      txs.push({
        id: `${monthKey}-${dayStr}-1`,
        type: 'expense',
        amountMinor: split2,
        currency: 'INR',
        occurredOn: dateStr,
        accountId: m2Template.method === 'cash' ? 'acc-cash' : 'acc-bank',
        categoryId: m2Template.categoryId,
        note: m2Template.note,
        method: m2Template.method,
        deletedAt: null,
      updatedAt: `${dateStr}T19:45:00Z`,
      });
    }
  }

  // 7. Stress test if enabled (~2,000 extra transactions)
  if (STRESS_TEST) {
    for (let i = 0; i < 2000; i++) {
      const day = Math.floor(rand() * maxDay) + 1;
      const dayStr = String(day).padStart(2, '0');
      const dateStr = `${monthKey}-${dayStr}`;
      const merchant = EVERYDAY_MERCHANTS[i % EVERYDAY_MERCHANTS.length];

      txs.push({
        id: `${monthKey}-stress-${i}`,
        type: 'expense',
        amountMinor: merchant.minMinor + (i % 10) * 1000,
        currency: 'INR',
        occurredOn: dateStr,
        accountId: 'acc-bank',
        categoryId: merchant.categoryId,
        note: `Stress Item ${i}: ${merchant.note}`,
        method: 'upi',
        deletedAt: null,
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
