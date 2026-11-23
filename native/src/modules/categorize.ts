/**
 * Categorization module: Automatic category guessing and rule-based learning.
 * Plain TypeScript module with no React or browser-dependent APIs.
 */

export const CATEGORIES = [
  'Food & Dining',
  'Groceries',
  'Transport',
  'Rent & Housing',
  'Bills & Utilities',
  'Shopping',
  'Entertainment',
  'Health',
  'Travel',
  'Education',
  'Subscriptions',
  'Personal Care',
  'Other',
] as const

export type CategoryName = typeof CATEGORIES[number]

/**
 * Palette with equal lightness and chroma (~OKLCH L0.76, C0.09) on dark surfaces.
 * None close to the accent lime (#c8f542).
 */
export const CATEGORY_PALETTE: Record<string, string> = {
  'Food & Dining': '#e8a87c',
  Groceries: '#82e0aa',
  Transport: '#76d7c4',
  Transportation: '#76d7c4',
  'Rent & Housing': '#bb8fce',
  'Housing & Rent': '#bb8fce',
  'Bills & Utilities': '#99a3a4',
  'Utilities & Bills': '#99a3a4',
  Shopping: '#85c1e9',
  Entertainment: '#f7b7a3',
  Health: '#7fb3d5',
  'Health & Fitness': '#7fb3d5',
  Travel: '#f8c471',
  Education: '#b0c4de',
  Subscriptions: '#aab7b8',
  'Personal Care': '#e59866',
  Investments: '#7fb3d5',
  Other: '#d7bde2',
}

const CATEGORY_RULES: [CategoryName, string[]][] = [
  [
    'Food & Dining',
    [
      'lunch', 'dinner', 'breakfast', 'coffee', 'cafe', 'chai', 'tea', 'pizza',
      'burger', 'biryani', 'restaurant', 'swiggy', 'zomato', 'snack', 'dosa',
      'bakery', 'meal', 'juice', 'ice cream', 'canteen', 'food', 'starbucks',
      'mcdonald', 'kfc', 'dominos', 'truffles', 'subway'
    ],
  ],
  [
    'Groceries',
    [
      'grocer', 'vegetable', 'fruit', 'milk', 'bigbasket', 'blinkit', 'zepto',
      'instamart', 'supermarket', 'dmart', 'kirana', 'eggs', 'rice', 'atta',
      'oil', 'curd', 'bread', 'paneer'
    ],
  ],
  [
    'Transport',
    [
      'uber', 'ola', 'rapido', 'taxi', 'cab', 'auto', 'petrol', 'diesel', 'fuel',
      'metro', 'bus', 'train', 'parking', 'toll', 'fastag', 'bike service', 'flight'
    ],
  ],
  [
    'Rent & Housing',
    [
      'rent', 'maintenance', 'society', 'deposit', 'furniture', 'plumber',
      'electrician', 'repair', 'mortgage', 'emi home'
    ],
  ],
  [
    'Bills & Utilities',
    [
      'electricity', 'water bill', 'gas', 'wifi', 'broadband', 'internet',
      'recharge', 'mobile bill', 'phone bill', 'airtel', 'jio', 'insurance',
      'tax', 'bill', 'dth', 'loan', 'emi'
    ],
  ],
  [
    'Shopping',
    [
      'amazon', 'flipkart', 'myntra', 'shirt', 'shoes', 'jacket', 'jeans',
      'dress', 'clothes', 'gadget', 'headphones', 'phone', 'laptop', 'gift',
      'ikea', 'shopping', 'zara', 'h&m'
    ],
  ],
  [
    'Entertainment',
    [
      'movie', 'cinema', 'concert', 'game', 'gaming', 'party', 'bar', 'pub',
      'beer', 'club', 'bowling', 'show', 'event', 'ticket', 'pvr', 'inox'
    ],
  ],
  [
    'Health',
    [
      'doctor', 'medicine', 'pharmacy', 'hospital', 'clinic', 'dental', 'gym',
      'lab test', 'yoga', 'vitamin', 'therapy', 'health', 'apollo', 'cult'
    ],
  ],
  [
    'Travel',
    [
      'flight', 'hotel', 'airbnb', 'trip', 'vacation', 'holiday', 'booking',
      'makemytrip', 'visa', 'resort', 'hostel', 'goa', 'manali'
    ],
  ],
  [
    'Education',
    [
      'course', 'book', 'tuition', 'udemy', 'school', 'college', 'exam',
      'fees', 'class', 'stationery', 'coaching', 'coursera'
    ],
  ],
  [
    'Subscriptions',
    [
      'netflix', 'spotify', 'prime', 'hotstar', 'youtube', 'icloud',
      'subscription', 'chatgpt', 'membership', 'saas', 'patreon'
    ],
  ],
  [
    'Personal Care',
    [
      'salon', 'haircut', 'spa', 'grooming', 'skincare', 'cosmetic', 'perfume',
      'barber', 'laundry'
    ],
  ],
]

/**
 * Normalizes a note for case-insensitive and whitespace-insensitive matching.
 */
export function normalizeNote(title: string): string {
  return title.toLowerCase().trim().replace(/\s+/g, ' ')
}

/**
 * Guesses category for a note.
 * Checks user-learned overrides first, then rule-based keywords.
 * Defaults to "Other" if no match found.
 */
export function guessCategory(title: string, learned: Record<string, string> = {}): string {
  const normalized = normalizeNote(title)
  if (!normalized) return 'Other'

  // Exact learned match
  if (learned[normalized]) {
    return learned[normalized]
  }

  // Keyword scoring
  let bestCategory: string = 'Other'
  let bestScore = 0

  for (const [category, keywords] of CATEGORY_RULES) {
    let score = 0
    for (const keyword of keywords) {
      if (normalized.includes(keyword)) {
        // Prefer longer, more specific keyword matches
        score += keyword.length
      }
    }
    if (score > bestScore) {
      bestCategory = category
      bestScore = score
    }
  }

  return bestCategory
}

// Alias for convenience
export const categorize = guessCategory

/**
 * Records a user correction for a note to remember in the future.
 */
export function learnCategory(
  title: string,
  category: string,
  currentLearned: Record<string, string> = {}
): Record<string, string> {
  const normalized = normalizeNote(title)
  if (!normalized) return currentLearned

  return {
    ...currentLearned,
    [normalized]: category,
  }
}
