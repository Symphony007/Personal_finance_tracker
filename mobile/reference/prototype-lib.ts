export type Method = 'upi' | 'cash'
export type Expense = { id: string; title: string; amount: number; date: string; category: string; method: Method }
export type AssetType = 'crypto' | 'mf' | 'stock' | 'savings'
export type Asset = { id: string; name: string; type: AssetType; ref?: string; manualPrice?: number }
export type InvTx = { id: string; assetId: string; dir: 'spent' | 'received'; amount: number; units: number; method: Method; date: string; note: string }

export const PALETTE: Record<string, string> = {
  'Food & Dining': '#c8f542', Groceries: '#8fd16a', Transport: '#5fb8d6', 'Rent & Housing': '#e6d36a',
  'Bills & Utilities': '#4fb59a', Shopping: '#d98aa8', Entertainment: '#e8836f', Health: '#6fc79a',
  Travel: '#6f93e0', Education: '#a78fe0', Subscriptions: '#d6d6d0', 'Personal Care': '#b8c48f', Other: '#6f7376',
}
export const TYPE_COLOR: Record<string, string> = { mf: '#c8f542', stock: '#6f93e0', crypto: '#a78fe0', savings: '#8e9396' }

const RULES: [string, string[]][] = [
  ['Food & Dining', ['lunch', 'dinner', 'breakfast', 'coffee', 'cafe', 'chai', 'tea', 'pizza', 'burger', 'biryani', 'restaurant', 'swiggy', 'zomato', 'snack', 'dosa', 'bakery', 'meal', 'juice', 'ice cream', 'canteen', 'food', 'starbucks', 'mcdonald', 'kfc', 'dominos']],
  ['Groceries', ['grocer', 'vegetable', 'fruit', 'milk', 'bigbasket', 'blinkit', 'zepto', 'instamart', 'supermarket', 'dmart', 'kirana', 'eggs', 'rice', 'atta']],
  ['Transport', ['uber', 'ola', 'rapido', 'taxi', 'cab', 'auto', 'petrol', 'diesel', 'fuel', 'metro', 'bus', 'train', 'parking', 'toll', 'fastag', 'bike service']],
  ['Rent & Housing', ['rent', 'maintenance', 'society', 'deposit', 'furniture', 'plumber', 'electrician', 'repair', 'mortgage', 'emi home']],
  ['Bills & Utilities', ['electricity', 'water bill', 'gas', 'wifi', 'broadband', 'internet', 'recharge', 'mobile bill', 'phone bill', 'airtel', 'jio', 'insurance', 'tax', 'bill', 'dth', 'loan', 'emi']],
  ['Shopping', ['amazon', 'flipkart', 'myntra', 'shirt', 'shoes', 'jacket', 'jeans', 'dress', 'clothes', 'gadget', 'headphones', 'phone', 'laptop', 'gift', 'ikea', 'shopping']],
  ['Entertainment', ['movie', 'cinema', 'concert', 'game', 'gaming', 'party', 'bar', 'pub', 'beer', 'club', 'bowling', 'show', 'event', 'ticket']],
  ['Health', ['doctor', 'medicine', 'pharmacy', 'hospital', 'clinic', 'dental', 'gym', 'lab test', 'yoga', 'vitamin', 'therapy', 'health']],
  ['Travel', ['flight', 'hotel', 'airbnb', 'trip', 'vacation', 'holiday', 'booking', 'makemytrip', 'visa', 'resort', 'hostel']],
  ['Education', ['course', 'book', 'tuition', 'udemy', 'school', 'college', 'exam', 'fees', 'class', 'stationery', 'coaching']],
  ['Subscriptions', ['netflix', 'spotify', 'prime', 'hotstar', 'youtube', 'icloud', 'subscription', 'chatgpt', 'membership', 'saas']],
  ['Personal Care', ['salon', 'haircut', 'spa', 'grooming', 'skincare', 'cosmetic', 'perfume', 'barber', 'laundry']],
]

const norm = (s: string) => s.toLowerCase().trim().replace(/\s+/g, ' ')

export function categorize(title: string, learned: Record<string, string> = {}): string {
  const t = norm(title)
  if (!t) return 'Other'
  if (learned[t]) return learned[t]
  let best = 'Other', bestScore = 0
  for (const [cat, words] of RULES) {
    let score = 0
    for (const w of words) if (t.includes(w)) score += w.length
    if (score > bestScore) { best = cat; bestScore = score }
  }
  return best
}
export const learnKey = norm

export const inr = (n: number, d = 0) =>
  (n < 0 ? '-' : '') + '₹' + Math.abs(n).toLocaleString('en-IN', { maximumFractionDigits: d, minimumFractionDigits: d })
export const today = () => new Date().toISOString().slice(0, 10)

// ---- live price sources (free, no API key) ----
export async function searchAssets(type: AssetType, q: string): Promise<{ name: string; ref: string }[]> {
  if (q.trim().length < 2) return []
  if (type === 'crypto') {
    const r = await fetch(`https://api.coingecko.com/api/v3/search?query=${encodeURIComponent(q)}`).then((r) => r.json())
    return (r.coins || []).slice(0, 6).map((c: any) => ({ name: `${c.name} (${c.symbol})`, ref: c.id }))
  }
  if (type === 'mf') {
    const r = await fetch(`https://api.mfapi.in/mf/search?q=${encodeURIComponent(q)}`).then((r) => r.json())
    return (r || []).slice(0, 6).map((m: any) => ({ name: m.schemeName, ref: String(m.schemeCode) }))
  }
  return []
}

export async function fetchPrices(assets: Asset[]): Promise<Record<string, number>> {
  const out: Record<string, number> = {}
  const crypto = assets.filter((a) => a.type === 'crypto' && a.ref)
  const jobs: Promise<void>[] = []
  if (crypto.length) {
    const ids = [...new Set(crypto.map((a) => a.ref))].join(',')
    jobs.push(
      fetch(`https://api.coingecko.com/api/v3/simple/price?ids=${ids}&vs_currencies=inr`)
        .then((r) => r.json())
        .then((d) => crypto.forEach((a) => { const p = d?.[a.ref!]?.inr; if (p) out[a.id] = p }))
        .catch(() => {}),
    )
  }
  assets.filter((a) => a.type === 'mf' && a.ref).forEach((a) =>
    jobs.push(
      fetch(`https://api.mfapi.in/mf/${a.ref}/latest`).then((r) => r.json())
        .then((d) => { const p = parseFloat(d?.data?.[0]?.nav); if (p) out[a.id] = p }).catch(() => {}),
    ),
  )
  await Promise.all(jobs)
  return out
}
