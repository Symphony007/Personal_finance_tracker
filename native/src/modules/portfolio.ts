/**
 * Portfolio module: Holdings, valuations, allocations, and gain/loss calculations.
 * All monetary amounts are integer paise.
 * Plain TypeScript module with no React or platform APIs.
 */

export type AssetType = 'crypto' | 'mf' | 'stock' | 'savings'
export type Method = 'upi' | 'cash'

export interface Asset {
  id: string
  name: string
  type: AssetType
  ref?: string
  manualPricePaise?: number
}

export interface InvestmentTx {
  id: string
  assetId: string
  dir: 'spent' | 'received'
  amountPaise: number
  units: number
  method: Method
  date: string // YYYY-MM-DD
  note: string
  createdAt: string
}

export interface Holding {
  id: string
  name: string
  type: AssetType
  ref?: string
  investedPaise: number
  units: number
  pricePaise: number
  valuePaise: number
  gainPaise: number
  gainPercentage: number
  transactions: InvestmentTx[]
}

export interface PortfolioTotals {
  valuePaise: number
  investedPaise: number
  gainPaise: number
  gainPercentage: number
}

export interface TypeAllocation {
  type: AssetType
  label: string
  valuePaise: number
  percentage: number
}

export const ASSET_TYPE_LABELS: Record<AssetType, string> = {
  mf: 'Mutual Funds',
  stock: 'Stocks',
  crypto: 'Crypto',
  savings: 'Savings',
}

export const ASSET_TYPE_COLORS: Record<AssetType, string> = {
  mf: '#85c1e9',
  stock: '#7fb3d5',
  crypto: '#bb8fce',
  savings: '#99a3a4',
}

/**
 * Calculates holdings for each asset given transactions and mock prices (in paise).
 */
export function calculateHoldings(
  assets: Asset[],
  transactions: InvestmentTx[],
  mockPricesPaise: Record<string, number> = {}
): Holding[] {
  return assets.map((asset) => {
    const txs = transactions.filter((t) => t.assetId === asset.id)
    const spentAmount = txs
      .filter((t) => t.dir === 'spent')
      .reduce((sum, t) => sum + t.amountPaise, 0)
    const receivedAmount = txs
      .filter((t) => t.dir === 'received')
      .reduce((sum, t) => sum + t.amountPaise, 0)
    const investedPaise = spentAmount - receivedAmount

    const spentUnits = txs
      .filter((t) => t.dir === 'spent')
      .reduce((sum, t) => sum + t.units, 0)
    const receivedUnits = txs
      .filter((t) => t.dir === 'received')
      .reduce((sum, t) => sum + t.units, 0)
    const units = spentUnits - receivedUnits

    let pricePaise = 0
    let valuePaise = 0

    if (asset.type === 'savings') {
      pricePaise = 100 // ₹1 per unit (or 100 paise)
      valuePaise = investedPaise
    } else {
      pricePaise = mockPricesPaise[asset.id] ?? asset.manualPricePaise ?? 0
      valuePaise = pricePaise > 0 ? Math.round(units * pricePaise) : investedPaise
    }

    const gainPaise = valuePaise - investedPaise
    const gainPercentage = investedPaise > 0 ? (gainPaise / investedPaise) * 100 : 0

    return {
      id: asset.id,
      name: asset.name,
      type: asset.type,
      ref: asset.ref,
      investedPaise,
      units,
      pricePaise,
      valuePaise,
      gainPaise,
      gainPercentage,
      transactions: txs,
    }
  })
}

/**
 * Calculates aggregate portfolio totals.
 */
export function calculatePortfolioTotals(holdings: Holding[]): PortfolioTotals {
  const valuePaise = holdings.reduce((sum, h) => sum + h.valuePaise, 0)
  const investedPaise = holdings.reduce((sum, h) => sum + h.investedPaise, 0)
  const gainPaise = valuePaise - investedPaise
  const gainPercentage = investedPaise > 0 ? (gainPaise / investedPaise) * 100 : 0

  return {
    valuePaise,
    investedPaise,
    gainPaise,
    gainPercentage,
  }
}

/**
 * Calculates asset type allocation breakdown.
 */
export function calculateTypeAllocation(holdings: Holding[]): TypeAllocation[] {
  const totals = calculatePortfolioTotals(holdings)
  const types: AssetType[] = ['mf', 'stock', 'crypto', 'savings']

  return types
    .map((type) => {
      const matching = holdings.filter((h) => h.type === type)
      const valuePaise = matching.reduce((sum, h) => sum + h.valuePaise, 0)
      const percentage = totals.valuePaise > 0 ? (valuePaise / totals.valuePaise) * 100 : 0

      return {
        type,
        label: ASSET_TYPE_LABELS[type],
        valuePaise,
        percentage,
      }
    })
    .filter((item) => item.valuePaise > 0)
}

/**
 * Calculates net invested in a specific month (spent - received in paise).
 */
export function netInvestedThisMonth(transactions: InvestmentTx[], monthKey: string): number {
  return transactions
    .filter((t) => t.date.startsWith(monthKey))
    .reduce((sum, t) => sum + (t.dir === 'spent' ? t.amountPaise : -t.amountPaise), 0)
}
