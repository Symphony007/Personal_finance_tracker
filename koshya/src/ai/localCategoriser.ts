import { TxType } from '../domain/types';

interface Rule {
  category: string;
  keywords: string[];
}

const RULES: Rule[] = [
  {
    category: 'Food and Dining',
    keywords: ['swiggy', 'zomato', 'restaurant', 'dinner', 'lunch', 'biryani', 'pizza', 'burger'],
  },
  {
    category: 'Groceries',
    keywords: ['zepto', 'blinkit', 'bigbasket', 'grocery', 'groceries', 'vegetables', 'milk', 'fruits'],
  },
  {
    category: 'Transport',
    keywords: ['uber', 'ola', 'rapido', 'metro', 'petrol', 'fuel', 'auto', 'bus', 'cab', 'train'],
  },
  {
    category: 'Cafes',
    keywords: ['coffee', 'cafe', 'tea', 'starbucks', 'blue tokai', 'chai'],
  },
  {
    category: 'Shopping',
    keywords: ['amazon', 'flipkart', 'myntra', 'clothes', 'shoes', 'shirt'],
  },
  {
    category: 'Utilities',
    keywords: ['electricity', 'bill', 'recharge', 'wifi', 'broadband', 'gas', 'water'],
  },
  {
    category: 'Entertainment',
    keywords: ['netflix', 'spotify', 'movie', 'cinema', 'game', 'concert'],
  },
  {
    category: 'Health',
    keywords: ['pharmacy', 'medicine', 'doctor', 'hospital', 'gym'],
  },
  {
    category: 'Rent',
    keywords: ['rent'],
  },
  {
    category: 'Income',
    keywords: ['salary', 'stipend', 'freelance', 'refund', 'payout', 'from'],
  },
];

/**
 * Returns category name or null based on keyword matching on note text.
 * For income entries default to "Income" when nothing matches; for expenses null.
 * No note (empty or whitespace) means null immediately.
 */
export function categorise(note: string | null | undefined, type: TxType = 'expense'): string | null {
  if (!note || note.trim().length === 0) {
    return null;
  }

  const lower = note.toLowerCase();

  for (const rule of RULES) {
    if (rule.category === 'Income' && type !== 'income') {
      continue;
    }
    for (const kw of rule.keywords) {
      if (lower.includes(kw)) {
        return rule.category;
      }
    }
  }

  if (type === 'income') {
    return 'Income';
  }

  return null;
}
