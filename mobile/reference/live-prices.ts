/**
 * ARCHIVED PROTOTYPE CODE FROM FIGMA MAKE
 * Live price search and fetching functions.
 * Moved to reference so it is not imported or built in Layer 1.
 */

export type AssetType = 'crypto' | 'mf' | 'stock' | 'savings'
export type Asset = { id: string; name: string; type: AssetType; ref?: string; manualPrice?: number }
export type InvTx = { id: string; assetId: string; dir: 'spent' | 'received'; amount: number; units: number; method: 'upi' | 'cash'; date: string; note: string }

export const TYPE_COLOR: Record<string, string> = { mf: '#c8f542', stock: '#6f93e0', crypto: '#a78fe0', savings: '#8e9396' }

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
