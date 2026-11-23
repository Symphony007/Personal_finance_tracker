import { useEffect, useMemo, useState } from 'react'
import {
  Asset, AssetType, Expense, InvTx, Method, PALETTE, TYPE_COLOR, categorize, fetchPrices, inr, learnKey, searchAssets, today,
} from './lib'

const LIME = '#c8f542', GOOD = '#6fe3a1', BAD = '#ff7a6b'
const TYPE_LABEL: Record<AssetType, string> = { mf: 'Mutual funds', stock: 'Stocks & gold', crypto: 'Crypto', savings: 'Savings' }
const TYPE_ORDER: AssetType[] = ['mf', 'stock', 'crypto', 'savings']
type Tab = 'home' | 'spend' | 'portfolio' | 'insights' | 'profile'

function useStored<T>(key: string, init: T) {
  const [v, setV] = useState<T>(() => {
    try { const s = localStorage.getItem(key); return s ? JSON.parse(s) : init } catch { return init }
  })
  useEffect(() => localStorage.setItem(key, JSON.stringify(v)), [key, v])
  return [v, setV] as const
}

const greeting = () => { const h = new Date().getHours(); return h < 12 ? 'Good morning' : h < 18 ? 'Good afternoon' : 'Good evening' }
const mkDate = (monthsAgo: number, day: number) => {
  const d = new Date(); d.setDate(1); d.setMonth(d.getMonth() - monthsAgo)
  return `${d.toISOString().slice(0, 7)}-${String(day).padStart(2, '0')}`
}
const niceDate = (d: string) => {
  const diff = Math.round((new Date(today()).getTime() - new Date(d).getTime()) / 864e5)
  return diff === 0 ? 'Today' : diff === 1 ? 'Yesterday' : new Date(d).toLocaleDateString('en', { day: 'numeric', month: 'short' })
}
const seedExpenses = (): Expense[] =>
  ([
    ['Rent', 14000, 0, 1, 'upi'], ['Swiggy dinner', 540, 0, 3, 'upi'], ['Uber to office', 320, 0, 4, 'upi'],
    ['Weekly vegetables', 460, 0, 5, 'cash'], ['Netflix', 649, 0, 6, 'upi'], ['Electricity bill', 1850, 0, 7, 'upi'],
    ['Haircut', 300, 0, 8, 'cash'], ['Movie with friends', 700, 0, 9, 'upi'], ['Rent', 14000, 1, 1, 'upi'],
    ['Groceries', 3200, 1, 8, 'upi'], ['Flight to Goa', 5400, 1, 14, 'upi'], ['Dinner out', 1800, 1, 20, 'upi'],
  ] as [string, number, number, number, Method][]).map(([title, amount, m, d, method], i) => ({
    id: 'e' + i, title, amount, date: mkDate(m, d), method, category: categorize(title),
  }))

type Sheet = null | { k: 'expense' } | { k: 'addAsset' } | { k: 'asset'; id: string }

export default function App() {
  const [expenses, setExpenses] = useStored<Expense[]>('fin2.expenses', seedExpenses())
  const [assets, setAssets] = useStored<Asset[]>('fin2.assets', [{ id: 'a0', name: 'Savings account', type: 'savings' }])
  const [invTxs, setInvTxs] = useStored<InvTx[]>('fin2.invtxs', [
    { id: 't0', assetId: 'a0', dir: 'spent', amount: 25000, units: 25000, method: 'upi', date: mkDate(0, 2), note: 'Monthly transfer' },
  ])
  const [profile, setProfile] = useStored<{ name: string; budget: number }>('fin2.profile', { name: '', budget: 0 })
  const [learned, setLearned] = useStored<Record<string, string>>('fin2.learned', {})
  const [tab, setTab] = useState<Tab>('home')
  const [sheet, setSheet] = useState<Sheet>(null)

  const [live, setLive] = useState<Record<string, number>>({})
  const [updated, setUpdated] = useState<Date | null>(null)
  const refKey = assets.map((a) => a.id + a.ref).join('|')
  useEffect(() => {
    let alive = true
    const run = async () => {
      const p = await fetchPrices(assets)
      if (alive && Object.keys(p).length) { setLive((o) => ({ ...o, ...p })); setUpdated(new Date()) }
    }
    run()
    const t = setInterval(run, 30000)
    return () => { alive = false; clearInterval(t) }
  }, [refKey]) // eslint-disable-line

  const holdings = useMemo(() => assets.map((a) => {
    const t = invTxs.filter((x) => x.assetId === a.id)
    const s = (d: string, f: 'amount' | 'units') => t.filter((x) => x.dir === d).reduce((n, x) => n + x[f], 0)
    const invested = s('spent', 'amount') - s('received', 'amount')
    const units = s('spent', 'units') - s('received', 'units')
    const price = a.type === 'savings' ? 1 : live[a.id] ?? a.manualPrice
    const isLive = a.type !== 'savings' && live[a.id] !== undefined
    const value = price !== undefined ? units * price : invested
    return { ...a, txs: t, invested, units, price, isLive, value }
  }), [assets, invTxs, live])
  const totals = holdings.reduce((o, h) => ({ value: o.value + h.value, invested: o.invested + h.invested }), { value: 0, invested: 0 })
  const go = (t: Tab) => { setTab(t); window.scrollTo({ top: 0 }) }
  const openAsset = (id: string) => setSheet({ k: 'asset', id })

  const common = { expenses, setExpenses, assets, setAssets, invTxs, setInvTxs, holdings, totals, profile, setProfile, learned, setLearned, updated, go, setSheet, openAsset }
  const showFab = tab === 'spend' || tab === 'portfolio'

  return (
    <div className="min-h-screen bg-[#0d0e0f]">
      <div className="pointer-events-none fixed inset-x-0 top-0 h-80 bg-[radial-gradient(ellipse_at_top,rgb(255_255_255/0.09),transparent_70%)]" />
      <div className="relative max-w-md mx-auto min-h-screen pb-32">
        {tab === 'home' && <Home {...common} />}
        {tab === 'spend' && <Spend {...common} />}
        {tab === 'portfolio' && <Portfolio {...common} />}
        {tab === 'insights' && <Insights {...common} />}
        {tab === 'profile' && <Profile {...common} />}

        {showFab && (
          <button aria-label="Add" onClick={() => setSheet({ k: tab === 'spend' ? 'expense' : 'addAsset' })}
            className="btn fixed z-20 bottom-24 right-[max(1.25rem,calc(50%-12.5rem))] w-14 h-14 grid place-items-center text-2xl shadow-lg shadow-black/50">+</button>
        )}

        <nav className="fixed bottom-5 left-1/2 -translate-x-1/2 z-20">
          <div className="glass bg-black/60 rounded-full p-1.5 flex gap-1">
            {([['home', 'Home'], ['spend', 'Spending'], ['portfolio', 'Portfolio'], ['insights', 'Insights']] as [Tab, string][]).map(([k, l]) => (
              <button key={k} onClick={() => go(k)} aria-label={l}
                className={`h-11 rounded-full flex items-center gap-2 transition-all ${tab === k ? 'bg-white/15 text-white px-4' : 'text-white/45 w-11 justify-center'}`}>
                <Icon k={k} />{tab === k && <span className="text-sm font-medium">{l}</span>}
              </button>
            ))}
          </div>
        </nav>

        {sheet && (
          <Modal onClose={() => setSheet(null)}>
            {sheet.k === 'expense' && <ExpenseForm {...common} onDone={() => setSheet(null)} />}
            {sheet.k === 'addAsset' && <AddAsset onCancel={() => setSheet(null)} onAdd={(a: Asset) => { setAssets([...assets, a]); setSheet({ k: 'asset', id: a.id }) }} />}
            {sheet.k === 'asset' && holdings.find((h) => h.id === sheet.id) && <AssetDetail {...common} h={holdings.find((h) => h.id === sheet.id)} onClose={() => setSheet(null)} />}
          </Modal>
        )}
      </div>
    </div>
  )
}

/* ---------- primitives ---------- */
function Icon({ k }: { k: Tab }) {
  const d: Record<string, string> = {
    home: 'M3 11l9-8 9 8v9a1 1 0 01-1 1h-5v-6H9v6H4a1 1 0 01-1-1z',
    spend: 'M4 20V10M10 20V4M16 20v-7M22 20H2',
    portfolio: 'M12 3a9 9 0 109 9h-9z M15 3.5A9 9 0 0120.500 9H15z',
    insights: 'M12 3l1.800 5.200L19 10l-5.200 1.800L12 17l-1.800-5.200L5 10l5.200-1.800z',
  }
  return <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinejoin="round" strokeLinecap="round"><path d={d[k]} /></svg>
}

function Modal({ children, onClose }: { children: React.ReactNode; onClose: () => void }) {
  return (
    <div className="fixed inset-0 z-30 flex items-end justify-center" onClick={onClose}>
      <div className="absolute inset-0 bg-black/60 backdrop-blur-sm" />
      <div onClick={(e) => e.stopPropagation()} className="sheet-in relative w-full max-w-md max-h-[90vh] overflow-auto rounded-t-[32px] bg-[#17181a] border-t border-white/10 px-6 pt-3 pb-8">
        <div className="w-10 h-1 rounded-full bg-white/15 mx-auto mb-5" />
        {children}
      </div>
    </div>
  )
}

function TopBar({ title, sub, profile, go, tab }: any) {
  return (
    <header className="px-6 pt-10 pb-4 flex items-center justify-between">
      <div>
        <h1 className="text-xl font-semibold tracking-tight">{title}</h1>
        {sub && <p className="text-xs text-white/45 mt-0.5">{sub}</p>}
      </div>
      <button onClick={() => go(tab === 'profile' ? 'home' : 'profile')} aria-label="Profile"
        className={`w-10 h-10 rounded-full glass grid place-items-center text-sm font-semibold ${tab === 'profile' ? 'ring-1 ring-[#c8f542]' : ''}`}>
        {profile.name ? profile.name[0].toUpperCase() : (
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round"><circle cx="12" cy="8" r="4" /><path d="M4 21c1.500-4 4.500-6 8-6s6.500 2 8 6" /></svg>
        )}
      </button>
    </header>
  )
}

const Seg = <T extends string>({ value, onChange, options }: { value: T; onChange: (v: T) => void; options: [T, string][] }) => (
  <div className="flex rounded-xl bg-white/5 p-1 text-xs">
    {options.map(([k, l]) => (
      <button type="button" key={k} onClick={() => onChange(k)}
        className={`flex-1 py-2 rounded-lg transition ${value === k ? 'bg-white/15 text-white' : 'text-white/45'}`}>{l}</button>
    ))}
  </div>
)

const Delta = ({ v, pct }: { v: number; pct?: number }) => (
  <span style={{ color: v >= 0 ? GOOD : BAD }}>{v >= 0 ? '+' : ''}{inr(v)}{pct !== undefined && <span className="opacity-70"> ({pct.toFixed(1)}%)</span>}</span>
)

function StackBar({ parts }: { parts: [string, number, string][] }) {
  const t = parts.reduce((n, p) => n + p[1], 0) || 1
  return (
    <div className="flex h-2.5 gap-[3px]">
      {parts.filter((p) => p[1] > 0).map(([k, v, c]) => <div key={k} className="rounded-full first:rounded-l-full" style={{ width: `${(v / t) * 100}%`, background: c }} />)}
    </div>
  )
}

function Section({ title, action, children }: { title: string; action?: React.ReactNode; children: React.ReactNode }) {
  return (
    <section>
      <div className="flex items-center justify-between mb-1"><h2 className="text-sm font-medium text-white/60">{title}</h2>{action}</div>
      {children}
    </section>
  )
}

function Ring({ pct, label }: { pct: number; label: string }) {
  const r = 24, c = 2 * Math.PI * r
  return (
    <div className="relative w-14 h-14">
      <svg viewBox="0 0 60 60" className="-rotate-90 w-full h-full">
        <circle cx="30" cy="30" r={r} fill="none" stroke="rgb(255 255 255 / 0.08)" strokeWidth="4" />
        <circle cx="30" cy="30" r={r} fill="none" stroke={pct > 1 ? BAD : LIME} strokeWidth="4" strokeLinecap="round" strokeDasharray={`${Math.min(pct, 1) * c} ${c}`} />
      </svg>
      <span className="absolute inset-0 grid place-items-center text-[11px] font-medium">{label}</span>
    </div>
  )
}

function Trend({ cur, prev }: { cur: number[]; prev: number[] }) {
  const W = 400, H = 120, n = cur.length
  const max = Math.max(...cur.filter((v) => !isNaN(v)), ...prev, 1)
  const pt = (v: number, i: number) => `${(i / (n - 1)) * W},${H - 6 - (v / max) * (H - 20)}`
  const line = (a: number[]) => a.map((v, i) => (isNaN(v) ? '' : `${i === 0 || isNaN(a[i - 1]) ? 'M' : 'L'}${pt(v, i)}`)).join(' ')
  const last = cur.filter((v) => !isNaN(v)).length - 1
  const [lx, ly] = pt(cur[last] ?? 0, last).split(',')
  return (
    <svg viewBox={`0 0 ${W} ${H}`} className="w-full h-28" preserveAspectRatio="none">
      <defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor={LIME} stopOpacity="0.18" /><stop offset="1" stopColor={LIME} stopOpacity="0" /></linearGradient></defs>
      <path d={line(prev)} fill="none" stroke="rgb(255 255 255 / 0.22)" strokeWidth="1.5" strokeDasharray="3 5" vectorEffect="non-scaling-stroke" />
      <path d={`${line(cur)} L${lx},${H} L0,${H} Z`} fill="url(#g)" />
      <path d={line(cur)} fill="none" stroke={LIME} strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" vectorEffect="non-scaling-stroke" />
      <circle cx={lx} cy={ly} r="4" fill={LIME} />
    </svg>
  )
}

/* ---------- derived helpers ---------- */
function useSpendStats(expenses: Expense[]) {
  const mk = today().slice(0, 7)
  const pm = new Date(); pm.setDate(1); pm.setMonth(pm.getMonth() - 1)
  const pk = pm.toISOString().slice(0, 7)
  const cur = expenses.filter((e) => e.date.startsWith(mk))
  const prev = expenses.filter((e) => e.date.startsWith(pk))
  const sum = (l: Expense[]) => l.reduce((n, e) => n + e.amount, 0)
  const total = sum(cur), lastTotal = sum(prev)
  const byCat = Object.entries(cur.reduce((m: Record<string, number>, e) => ((m[e.category] = (m[e.category] || 0) + e.amount), m), {})).sort((a, b) => b[1] - a[1]) as [string, number][]
  const now = new Date()
  const dim = new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate()
  const cum = (l: Expense[], upto: number) => { let a = 0; return Array.from({ length: dim }, (_, i) => (i < upto ? (a += l.filter((e) => +e.date.slice(8) === i + 1).reduce((x, e) => x + e.amount, 0)) : NaN)) }
  return { mk, cur, prev, total, lastTotal, byCat, delta: lastTotal ? ((total - lastTotal) / lastTotal) * 100 : 0, curCum: cum(cur, now.getDate()), prevCum: cum(prev, dim), day: now.getDate(), dim }
}

function netInvestedThisMonth(invTxs: InvTx[]) {
  const mk = today().slice(0, 7)
  return invTxs.filter((t) => t.date.startsWith(mk)).reduce((n, t) => n + (t.dir === 'spent' ? t.amount : -t.amount), 0)
}

function Allocation({ holdings, total }: { holdings: any[]; total: number }) {
  const parts = TYPE_ORDER.map((t) => [t, holdings.filter((h) => h.type === t).reduce((n, h) => n + h.value, 0)] as [AssetType, number]).filter((p) => p[1] > 0)
  if (!parts.length) return null
  return (
    <div>
      <StackBar parts={parts.map(([t, v]) => [t, v, TYPE_COLOR[t]])} />
      <div className="grid grid-cols-2 gap-x-6 gap-y-2 mt-4">
        {parts.map(([t, v]) => (
          <div key={t} className="flex items-center gap-2 text-xs"><i className="w-2 h-2 rounded-sm" style={{ background: TYPE_COLOR[t] }} />
            <span className="flex-1 text-white/60">{TYPE_LABEL[t]}</span><span>{Math.round((v / Math.max(total, 1)) * 100)}%</span></div>
        ))}
      </div>
    </div>
  )
}

/* ---------- Home ---------- */
function Home(p: any) {
  const { profile, go, totals, holdings, expenses, invTxs, openAsset } = p
  const st = useSpendStats(expenses)
  const pl = totals.value - totals.invested
  const invested = netInvestedThisMonth(invTxs)
  const insight = st.byCat[0]
    ? (st.lastTotal > 0 ? `Spending is ${Math.abs(st.delta).toFixed(0)}% ${st.delta > 0 ? 'above' : 'below'} last month` : `${st.byCat[0][0]} is your biggest category`)
    : 'Add your first expense to get insights'
  const activity = [
    ...expenses.map((e: Expense) => ({ id: e.id, t: e.title, sub: `${e.category} · ${e.method.toUpperCase()}`, amt: -e.amount, date: e.date, c: PALETTE[e.category] })),
    ...invTxs.map((t: InvTx) => { const a = holdings.find((h: any) => h.id === t.assetId); return { id: t.id, t: a?.name ?? 'Asset', sub: `${t.dir === 'spent' ? 'Invested' : 'Received'} · ${t.method.toUpperCase()}`, amt: t.dir === 'spent' ? -t.amount : t.amount, date: t.date, c: TYPE_COLOR[a?.type ?? 'savings'] } }),
  ].sort((a, b) => b.date.localeCompare(a.date)).slice(0, 6)
  return (
    <div>
      <TopBar title={profile.name ? `${greeting()}, ${profile.name}` : greeting()} sub="You're on track, keep it up" {...{ profile, go }} tab="home" />
      <div className="px-5">
        <div className="glass rounded-[28px] p-5">
          <p className="label">Your total net worth</p>
          <p className="text-[2.6rem] font-semibold tracking-tight leading-tight mt-1">{inr(totals.value)}</p>
          <p className="text-xs mt-1.5"><Delta v={pl} pct={totals.invested > 0 ? (pl / totals.invested) * 100 : 0} /> <span className="text-white/45">all time</span></p>
          <div className="mt-5"><StackBar parts={TYPE_ORDER.map((t) => [t, holdings.filter((h: any) => h.type === t).reduce((n: number, h: any) => n + h.value, 0), TYPE_COLOR[t]] as [string, number, string])} /></div>
        </div>
      </div>

      <div className="mt-6 rounded-t-[32px] bg-[#151617] border-t border-white/[0.07] px-6 pt-6 pb-4 space-y-7 rise min-h-[60vh]">
        <button onClick={() => go('insights')} className="w-full text-left flex items-center gap-3">
          <span className="w-9 h-9 rounded-full grid place-items-center bg-[#c8f542]/12 text-[#c8f542]"><Icon k="insights" /></span>
          <span className="flex-1"><span className="block text-sm font-medium">{insight}</span>
            <span className="block text-xs text-white/45 mt-0.5">{inr(invested)} invested this month</span></span>
          <span className="text-white/30">›</span>
        </button>

        <div>
          {[
            ['Spent this month', st.total, 'spend', st.delta],
            ['Savings & investments', totals.value, 'portfolio', null],
          ].map(([l, v, to, d]: any) => (
            <button key={l} onClick={() => go(to)} className="row w-full text-left">
              <span className="flex-1 text-sm">{l}</span>
              {d !== null && st.lastTotal > 0 && <span className="text-xs" style={{ color: d > 0 ? BAD : GOOD }}>{d > 0 ? '↑' : '↓'}{Math.abs(d).toFixed(0)}%</span>}
              <span className="text-sm font-medium">{inr(v)}</span><span className="text-white/30">›</span>
            </button>
          ))}
        </div>

        {holdings.filter((h: any) => h.type !== 'savings').length > 0 && (
          <Section title="Live prices">
            {holdings.filter((h: any) => h.type !== 'savings').slice(0, 4).map((h: any) => (
              <button key={h.id} onClick={() => openAsset(h.id)} className="row w-full text-left">
                <span className="flex-1 text-sm truncate">{h.name}</span>
                <span className="text-sm flex items-center gap-1.5">{h.price !== undefined ? inr(h.price, 2) : '-'}{h.isLive && <i className="w-1.5 h-1.5 rounded-full animate-pulse" style={{ background: GOOD }} />}</span>
              </button>
            ))}
          </Section>
        )}

        <Section title="Recent activity" action={<button onClick={() => go('spend')} className="text-xs" style={{ color: LIME }}>View all</button>}>
          {activity.map((a) => (
            <div key={a.id} className="row">
              <span className="w-9 h-9 rounded-full grid place-items-center text-xs font-semibold text-black/80" style={{ background: a.c }}>{a.t[0].toUpperCase()}</span>
              <div className="flex-1 min-w-0"><p className="text-sm truncate">{a.t}</p><p className="text-[11px] text-white/40">{a.sub} · {niceDate(a.date)}</p></div>
              <span className="text-sm font-medium" style={{ color: a.amt > 0 ? GOOD : undefined }}>{a.amt > 0 ? '+' : '-'}{inr(Math.abs(a.amt))}</span>
            </div>
          ))}
        </Section>
      </div>
    </div>
  )
}

/* ---------- Spending ---------- */
function Spend(p: any) {
  const { expenses, setExpenses, learned, setLearned, profile, go } = p
  const st = useSpendStats(expenses)
  const budget = profile.budget
  const [editing, setEditing] = useState<string | null>(null)
  const list = [...st.cur].sort((a, b) => b.date.localeCompare(a.date))
  const recat = (e: Expense, cat: string) => {
    setExpenses(expenses.map((x: Expense) => (x.id === e.id ? { ...x, category: cat } : x)))
    setLearned({ ...learned, [learnKey(e.title)]: cat }); setEditing(null)
  }
  return (
    <div>
      <TopBar title="Spending" sub={new Date().toLocaleString('en', { month: 'long', year: 'numeric' })} {...{ profile, go }} tab="spend" />
      <div className="px-6 space-y-8 rise">
        <div>
          <div className="flex items-end justify-between">
            <div>
              <p className="label">Spent this month</p>
              <p className="text-[2.6rem] font-semibold tracking-tight leading-tight mt-1">{inr(st.total)}</p>
              {st.lastTotal > 0 && <p className="text-xs mt-1" style={{ color: st.delta > 0 ? BAD : GOOD }}>{st.delta > 0 ? '↑' : '↓'} {Math.abs(st.delta).toFixed(0)}% <span className="text-white/45">vs last month</span></p>}
            </div>
            {budget > 0 && <Ring pct={st.total / budget} label={`${Math.round((st.total / budget) * 100)}%`} />}
          </div>
          <div className="-mx-6 mt-4"><Trend cur={st.curCum} prev={st.prevCum} /></div>
          <div className="flex gap-4 text-[11px] text-white/40 mt-1">
            <span className="flex items-center gap-1.5"><i className="w-3 h-0.5" style={{ background: LIME }} />This month</span>
            <span className="flex items-center gap-1.5"><i className="w-3 h-0.5 bg-white/25" />Last month</span>
            {budget > 0 && <span className="ml-auto">Limit {inr(budget)}</span>}
          </div>
        </div>

        {st.byCat.length > 0 && (
          <Section title="By category">
            <div className="mt-3"><StackBar parts={st.byCat.map(([k, v]) => [k, v, PALETTE[k]])} /></div>
            <div className="mt-2">
              {st.byCat.map(([k, v]) => (
                <div key={k} className="row !py-3"><i className="w-2.5 h-2.5 rounded-sm" style={{ background: PALETTE[k] }} /><span className="flex-1 text-sm">{k}</span>
                  <span className="text-sm">{inr(v)}</span><span className="text-xs text-white/40 w-9 text-right">{Math.round((v / st.total) * 100)}%</span></div>
              ))}
            </div>
          </Section>
        )}

        <Section title="Transactions">
          {list.map((e) => (
            <div key={e.id}>
              <div className="row">
                <span className="w-9 h-9 rounded-full grid place-items-center text-xs font-semibold text-black/80" style={{ background: PALETTE[e.category] }}>{e.title[0].toUpperCase()}</span>
                <div className="flex-1 min-w-0">
                  <p className="text-sm truncate">{e.title}</p>
                  <button onClick={() => setEditing(editing === e.id ? null : e.id)} className="text-[11px] text-white/40 hover:text-white/80">{e.category} · {e.method.toUpperCase()} · {niceDate(e.date)}</button>
                </div>
                <span className="text-sm font-medium">-{inr(e.amount)}</span>
                <button aria-label="Delete" onClick={() => setExpenses(expenses.filter((x: Expense) => x.id !== e.id))} className="text-white/20 hover:text-white/70 text-lg leading-none">×</button>
              </div>
              {editing === e.id && (
                <div className="flex flex-wrap gap-1.5 pb-3">
                  {Object.keys(PALETTE).map((c) => (
                    <button key={c} onClick={() => recat(e, c)} className="px-2.5 py-1 rounded-full text-[11px] border border-white/10 hover:border-white/40"
                      style={e.category === c ? { background: PALETTE[c], color: '#0b0d06', borderColor: 'transparent' } : {}}>{c}</button>
                  ))}
                </div>
              )}
            </div>
          ))}
          {!list.length && <p className="text-sm text-white/40 py-6">No expenses yet this month. Tap + to add one.</p>}
          <p className="text-[11px] text-white/25 mt-4">Tap a category to correct it. It will remember your choice.</p>
        </Section>
      </div>
    </div>
  )
}

function ExpenseForm({ expenses, setExpenses, learned, onDone }: any) {
  const [title, setTitle] = useState('')
  const [amount, setAmount] = useState('')
  const [method, setMethod] = useState<Method>('upi')
  const guess = categorize(title, learned)
  return (
    <form className="space-y-4" onSubmit={(e) => {
      e.preventDefault()
      if (!title.trim() || !(+amount > 0)) return
      setExpenses([{ id: crypto.randomUUID(), title: title.trim(), amount: +amount, date: today(), method, category: guess }, ...expenses]); onDone()
    }}>
      <h2 className="text-lg font-semibold">New expense</h2>
      <input autoFocus className="field" placeholder="What was it for? e.g. Dinner at Truffles" value={title} onChange={(e) => setTitle(e.target.value)} />
      <div className="flex gap-2">
        <input className="field" type="number" inputMode="decimal" placeholder="Amount ₹" value={amount} onChange={(e) => setAmount(e.target.value)} />
        <div className="w-36 shrink-0"><Seg value={method} onChange={setMethod} options={[['upi', 'UPI'], ['cash', 'Cash']]} /></div>
      </div>
      <p className="text-xs text-white/50 h-6 flex items-center gap-2">
        {title.trim() ? <>Auto category <span className="px-2.5 py-1 rounded-full text-black/80 font-medium" style={{ background: PALETTE[guess] }}>{guess}</span></> : 'Category is picked automatically'}
      </p>
      <button className="btn w-full py-3.5 text-sm">Add expense</button>
    </form>
  )
}

/* ---------- Portfolio ---------- */
function Portfolio(p: any) {
  const { holdings, totals, updated, profile, go, openAsset, setSheet } = p
  const pl = totals.value - totals.invested
  return (
    <div>
      <TopBar title="Portfolio" sub="Your investments and savings in one view" {...{ profile, go }} tab="portfolio" />
      <div className="px-5">
        <div className="glass rounded-[28px] p-5">
          <div className="flex justify-between"><p className="label">Total portfolio</p>
            <p className="text-[11px] text-white/45 flex items-center gap-1.5"><i className={`w-1.5 h-1.5 rounded-full ${updated ? 'animate-pulse' : 'bg-white/30'}`} style={updated ? { background: GOOD } : {}} />
              {updated ? `Live · ${updated.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}` : 'Prices idle'}</p></div>
          <p className="text-[2.6rem] font-semibold tracking-tight leading-tight mt-1">{inr(totals.value)}</p>
          <p className="text-xs mt-1.5"><Delta v={pl} pct={totals.invested > 0 ? (pl / totals.invested) * 100 : 0} /> <span className="text-white/45">on {inr(totals.invested)} invested</span></p>
          <div className="mt-6"><Allocation holdings={holdings} total={totals.value} /></div>
        </div>
      </div>

      <div className="px-6 mt-8 space-y-8 rise">
        {TYPE_ORDER.map((t) => {
          const hs = holdings.filter((h: any) => h.type === t)
          if (!hs.length) return null
          const gv = hs.reduce((n: number, h: any) => n + h.value, 0)
          const gi = hs.reduce((n: number, h: any) => n + h.invested, 0)
          return (
            <Section key={t} title={`${TYPE_LABEL[t as AssetType]}`} action={<span className="text-xs text-white/60">{inr(gv)} <span className="text-white/30">· {Math.round((gv / Math.max(totals.value, 1)) * 100)}%</span></span>}>
              {hs.map((h: any) => {
                const hpl = h.value - h.invested
                return (
                  <button key={h.id} onClick={() => openAsset(h.id)} className="row w-full text-left">
                    <span className="w-1 h-9 rounded-full" style={{ background: TYPE_COLOR[t] }} />
                    <div className="flex-1 min-w-0">
                      <p className="text-sm truncate">{h.name}</p>
                      {t !== 'savings' && (
                        <p className="text-[11px] text-white/40 flex items-center gap-1.5">
                          {h.units.toLocaleString('en-IN', { maximumFractionDigits: 4 })} × {h.price !== undefined ? inr(h.price, 2) : 'set price'}
                          {h.isLive && <i className="w-1.5 h-1.5 rounded-full animate-pulse" style={{ background: GOOD }} />}
                        </p>
                      )}
                      {t === 'savings' && <p className="text-[11px] text-white/40">Balance</p>}
                    </div>
                    <div className="text-right">
                      <p className="text-sm font-medium">{inr(h.value)}</p>
                      {t !== 'savings' && <p className="text-[11px]" style={{ color: hpl >= 0 ? GOOD : BAD }}>{hpl >= 0 ? '+' : ''}{gi > 0 && h.invested > 0 ? ((hpl / h.invested) * 100).toFixed(1) + '%' : inr(hpl)}</p>}
                    </div>
                  </button>
                )
              })}
            </Section>
          )
        })}
        {!holdings.length && <p className="text-sm text-white/40">Nothing here yet. Tap + to add a fund, stock, crypto or savings account.</p>}
      </div>
    </div>
  )
}

function AddAsset({ onAdd, onCancel }: { onAdd: (a: Asset) => void; onCancel: () => void }) {
  const [type, setType] = useState<AssetType>('mf')
  const [name, setName] = useState('')
  const [ref, setRef] = useState<string | undefined>()
  const [results, setResults] = useState<{ name: string; ref: string }[]>([])
  const [price, setPrice] = useState('')
  const searchable = type === 'crypto' || type === 'mf'
  useEffect(() => {
    if (!searchable || ref) return
    const t = setTimeout(() => searchAssets(type, name).then(setResults).catch(() => setResults([])), 350)
    return () => clearTimeout(t)
  }, [name, type, ref, searchable])
  const ok = name.trim() && (!searchable || ref)
  return (
    <form className="space-y-4" onSubmit={(e) => { e.preventDefault(); if (ok) onAdd({ id: crypto.randomUUID(), name: name.trim(), type, ref, manualPrice: +price > 0 ? +price : undefined }) }}>
      <h2 className="text-lg font-semibold">Add asset</h2>
      <div className="grid grid-cols-4 gap-1 rounded-xl bg-white/5 p-1 text-[11px]">
        {TYPE_ORDER.map((t) => (
          <button type="button" key={t} onClick={() => { setType(t); setName(''); setRef(undefined); setResults([]) }}
            className={`py-2 rounded-lg ${type === t ? 'bg-white/15 text-white' : 'text-white/45'}`}>{{ mf: 'Fund', stock: 'Stock', crypto: 'Crypto', savings: 'Savings' }[t]}</button>
        ))}
      </div>
      <input className="field" placeholder={type === 'crypto' ? 'Search coin, e.g. Bitcoin' : type === 'mf' ? 'Search fund, e.g. Nifty 50 index' : 'Name, e.g. HDFC Bank, Gold, FD'}
        value={name} onChange={(e) => { setName(e.target.value); setRef(undefined) }} />
      {searchable && !ref && results.length > 0 && (
        <ul className="rounded-xl bg-white/5 max-h-48 overflow-auto">
          {results.map((r) => <li key={r.ref}><button type="button" className="w-full text-left text-xs px-3 py-2.5 hover:bg-white/5" onClick={() => { setName(r.name); setRef(r.ref); setResults([]) }}>{r.name}</button></li>)}
        </ul>
      )}
      {searchable && ref && <p className="text-[11px]" style={{ color: GOOD }}>Linked to live prices</p>}
      {type === 'stock' && <input className="field" type="number" placeholder="Current price per unit ₹ (editable later)" value={price} onChange={(e) => setPrice(e.target.value)} />}
      <div className="flex gap-2">
        <button type="button" onClick={onCancel} className="flex-1 py-3 rounded-full bg-white/5 text-sm">Cancel</button>
        <button disabled={!ok} className="btn flex-1 py-3 text-sm">Add</button>
      </div>
    </form>
  )
}

function AssetDetail({ h, assets, setAssets, invTxs, setInvTxs, onClose }: any) {
  const [dir, setDir] = useState<'spent' | 'received'>('spent')
  const [method, setMethod] = useState<Method>('upi')
  const [amount, setAmount] = useState('')
  const [units, setUnits] = useState('')
  const [note, setNote] = useState('')
  const [date, setDate] = useState(today())
  const priced = h.type !== 'savings'
  const hpl = h.value - h.invested
  const submit = (e: React.FormEvent) => {
    e.preventDefault()
    const amt = +amount
    if (!(amt > 0)) return
    let u = +units
    if (!priced) u = amt
    else if (!(u > 0)) u = h.price ? amt / h.price : 0
    setInvTxs([{ id: crypto.randomUUID(), assetId: h.id, dir, amount: amt, units: u, method, date, note }, ...invTxs])
    setAmount(''); setUnits(''); setNote('')
  }
  return (
    <div className="space-y-6">
      <div>
        <p className="text-xs text-white/45">{TYPE_LABEL[h.type as AssetType]}</p>
        <h2 className="text-lg font-semibold leading-snug">{h.name}</h2>
        <div className="grid grid-cols-3 gap-4 mt-4">
          <div><p className="label">Value</p><p className="text-sm font-medium mt-1">{inr(h.value)}</p></div>
          <div><p className="label">Invested</p><p className="text-sm font-medium mt-1">{inr(h.invested)}</p></div>
          <div><p className="label">Gain</p><p className="text-sm font-medium mt-1"><Delta v={hpl} /></p></div>
        </div>
        {priced && <p className="text-xs text-white/50 mt-4 flex items-center gap-1.5">{h.units.toLocaleString('en-IN', { maximumFractionDigits: 4 })} units at {h.price !== undefined ? inr(h.price, 2) : 'no price'}
          {h.isLive && <><i className="w-1.5 h-1.5 rounded-full animate-pulse" style={{ background: GOOD }} /> live</>}</p>}
      </div>
      {h.type === 'stock' && (
        <label className="flex items-center justify-between text-xs text-white/55">Current price per unit
          <input type="number" className="field !w-32 text-right" value={h.manualPrice ?? ''} placeholder="₹"
            onChange={(e) => setAssets(assets.map((a: Asset) => (a.id === h.id ? { ...a, manualPrice: +e.target.value || undefined } : a)))} />
        </label>
      )}
      <form onSubmit={submit} className="space-y-3">
        <Seg value={dir} onChange={setDir} options={[['spent', priced ? 'Spent / bought' : 'Deposit'], ['received', priced ? 'Received / sold' : 'Withdraw']]} />
        <div className="flex gap-2">
          <input className="field" type="number" inputMode="decimal" placeholder="Amount ₹" value={amount} onChange={(e) => setAmount(e.target.value)} />
          {priced && <input className="field" type="number" inputMode="decimal" placeholder="Units (auto)" value={units} onChange={(e) => setUnits(e.target.value)} />}
        </div>
        <div className="flex gap-2">
          <div className="w-36 shrink-0"><Seg value={method} onChange={setMethod} options={[['upi', 'UPI'], ['cash', 'Cash']]} /></div>
          <input className="field" type="date" value={date} onChange={(e) => setDate(e.target.value)} />
        </div>
        <input className="field" placeholder="Note (optional)" value={note} onChange={(e) => setNote(e.target.value)} />
        <button className="btn w-full py-3.5 text-sm">Record transaction</button>
      </form>
      <Section title="History">
        {h.txs.map((t: InvTx) => (
          <div key={t.id} className="row text-sm">
            <span className="w-5 text-center" style={{ color: t.dir === 'spent' ? LIME : GOOD }}>{t.dir === 'spent' ? '↑' : '↓'}</span>
            <div className="flex-1 min-w-0"><p className="truncate text-[13px]">{t.note || (t.dir === 'spent' ? 'Spent' : 'Received')}</p>
              <p className="text-[11px] text-white/40">{t.method.toUpperCase()} · {niceDate(t.date)}{priced && t.units ? ` · ${t.units.toLocaleString('en-IN', { maximumFractionDigits: 4 })} units` : ''}</p></div>
            <span>{t.dir === 'received' ? '+' : ''}{inr(t.amount)}</span>
            <button aria-label="Delete" onClick={() => setInvTxs(invTxs.filter((x: InvTx) => x.id !== t.id))} className="text-white/20 hover:text-white/70 text-lg leading-none">×</button>
          </div>
        ))}
      </Section>
      <button className="text-xs text-white/35 hover:text-[#ff7a6b]"
        onClick={() => { if (confirm('Remove this asset and its transactions?')) { setAssets(assets.filter((a: Asset) => a.id !== h.id)); setInvTxs(invTxs.filter((x: InvTx) => x.assetId !== h.id)); onClose() } }}>Remove asset</button>
    </div>
  )
}

/* ---------- Insights ---------- */
function Insights(p: any) {
  const { expenses, invTxs, totals, holdings, profile, go } = p
  const st = useSpendStats(expenses)
  const cc = Object.fromEntries(st.byCat)
  const lc = st.prev.reduce((m: Record<string, number>, e: Expense) => ((m[e.category] = (m[e.category] || 0) + e.amount), m), {})
  const invested = netInvestedThisMonth(invTxs)
  const pl = totals.value - totals.invested
  const upi = st.cur.filter((e) => e.method === 'upi').reduce((n, e) => n + e.amount, 0)
  const projected = (st.total / st.day) * st.dim
  const ratio = st.total > 0 ? invested / st.total : 0
  const top = st.byCat[0]

  const notes: { t: string; b: string }[] = []
  if (top) notes.push({ t: `${top[0]} leads your spending`, b: `${inr(top[1])}, ${Math.round((top[1] / st.total) * 100)}% of this month's total.` })
  if (st.lastTotal > 0) notes.push({ t: `Spending is ${Math.abs(st.delta).toFixed(0)}% ${st.delta > 0 ? 'above' : 'below'} last month`, b: `${inr(st.total)} so far versus ${inr(st.lastTotal)} for all of last month.` })
  const jumps = Object.keys(cc).map((k) => [k, cc[k] - (lc[k] || 0)] as [string, number]).sort((a, b) => b[1] - a[1])
  if (jumps[0] && jumps[0][1] > 0 && st.lastTotal > 0) notes.push({ t: `${jumps[0][0]} grew the most`, b: `Up ${inr(jumps[0][1])} compared with last month.` })
  if (st.total > 0) notes.push({ t: `Projected month-end spend ${inr(projected)}`, b: `You are averaging ${inr(st.total / st.day)} a day.` + (st.lastTotal > 0 ? (projected > st.lastTotal ? ` That is ${inr(projected - st.lastTotal)} above last month.` : ` That is ${inr(st.lastTotal - projected)} below last month.`) : '') })
  notes.push(invested > 0
    ? { t: `${inr(invested)} added to savings and investments`, b: 'Steady monthly contributions compound far better than occasional large ones.' }
    : { t: 'Nothing invested this month yet', b: 'Even a small recurring amount builds the habit. Add a transaction in Portfolio.' })
  if (st.total > 0 && invested > 0) notes.push({ t: `You invest ${inr(ratio * 100)} for every ${inr(100)} you spend`, b: ratio < 0.25 ? 'Spending outweighs investing heavily. Trim your largest discretionary category first.' : 'A healthy balance between spending and building wealth.' })
  const best = [...holdings].filter((h: any) => h.type !== 'savings' && h.invested > 0).sort((a: any, b: any) => (b.value - b.invested) / b.invested - (a.value - a.invested) / a.invested)[0]
  if (best) notes.push({ t: `${best.name} is your best performer`, b: `${((best.value - best.invested) / best.invested * 100).toFixed(1)}% return on ${inr(best.invested)} invested.` })

  const catRows = Object.keys({ ...cc, ...lc }).map((k) => [k, cc[k] || 0, lc[k] || 0] as [string, number, number]).sort((a, b) => b[1] - a[1]).slice(0, 6)
  const cmax = Math.max(...catRows.flatMap((r) => [r[1], r[2]]), 1)
  return (
    <div>
      <TopBar title="Insights" sub="AI analysis of your money" {...{ profile, go }} tab="insights" />
      <div className="px-6 space-y-9 rise">
        <Section title="Spending vs investments">
          <div className="grid grid-cols-3 gap-4 mt-3 mb-5">
            {[['Spent', inr(st.total)], ['Invested', inr(Math.max(invested, 0))], ['UPI share', st.total ? Math.round((upi / st.total) * 100) + '%' : '-']].map(([l, v]) => (
              <div key={l}><p className="label">{l}</p><p className="text-lg font-semibold mt-1">{v}</p></div>
            ))}
          </div>
          <StackBar parts={[['s', st.total, LIME], ['i', Math.max(invested, 0), '#6f93e0']]} />
          <div className="flex gap-5 text-[11px] text-white/45 mt-3">
            <span className="flex items-center gap-1.5"><i className="w-2 h-2 rounded-sm" style={{ background: LIME }} />Spent</span>
            <span className="flex items-center gap-1.5"><i className="w-2 h-2 rounded-sm bg-[#6f93e0]" />Invested</span>
            <span className="ml-auto">Portfolio <Delta v={pl} /></span>
          </div>
        </Section>

        <Section title="AI analysis">
          <div className="mt-2">
            {notes.map((n, i) => (
              <div key={i} className="row items-start">
                <span className="mt-1.5 w-1.5 h-1.5 rounded-full shrink-0" style={{ background: LIME }} />
                <div><p className="text-sm">{n.t}</p><p className="text-xs text-white/45 mt-0.5 leading-relaxed">{n.b}</p></div>
              </div>
            ))}
          </div>
        </Section>

        {catRows.length > 0 && (
          <Section title="Categories, this vs last month">
            <div className="mt-3 space-y-4">
              {catRows.map(([k, a, b]) => (
                <div key={k}>
                  <div className="flex justify-between text-xs mb-1.5"><span>{k}</span><span className="text-white/45">{inr(a)}</span></div>
                  <div className="h-1.5 rounded-full bg-white/5 mb-1"><div className="h-full rounded-full" style={{ width: `${(a / cmax) * 100}%`, background: PALETTE[k] }} /></div>
                  <div className="h-1 rounded-full bg-white/5"><div className="h-full rounded-full bg-white/25" style={{ width: `${(b / cmax) * 100}%` }} /></div>
                </div>
              ))}
            </div>
          </Section>
        )}
      </div>
    </div>
  )
}

/* ---------- Profile ---------- */
function Profile(p: any) {
  const { profile, setProfile, expenses, setExpenses, assets, setAssets, invTxs, setInvTxs, learned, setLearned, totals, go } = p
  const exportData = () => {
    const blob = new Blob([JSON.stringify({ profile, expenses, assets, invTxs }, null, 2)], { type: 'application/json' })
    const a = document.createElement('a'); a.href = URL.createObjectURL(blob); a.download = 'finance-data.json'; a.click()
  }
  return (
    <div>
      <TopBar title="Profile" {...{ profile, go }} tab="profile" />
      <div className="px-6 space-y-8 rise">
        <div className="flex flex-col items-center text-center pt-2">
          <div className="w-20 h-20 rounded-full grid place-items-center text-3xl font-semibold text-black/80" style={{ background: LIME }}>{profile.name ? profile.name[0].toUpperCase() : '?'}</div>
          <input className="bg-transparent text-center text-xl font-semibold mt-4 w-full" placeholder="Your name" value={profile.name} onChange={(e) => setProfile({ ...profile, name: e.target.value })} />
          <p className="text-xs text-white/40 mt-1">Tap the name to edit</p>
        </div>
        <div className="grid grid-cols-4 text-center border-y border-white/[0.07] py-4">
          {[['Expenses', expenses.length], ['Assets', assets.length], ['Net worth', inr(totals.value)], ['Learned', Object.keys(learned).length]].map(([l, v]) => (
            <div key={l as string}><p className="text-sm font-semibold">{v}</p><p className="text-[10px] text-white/40 mt-0.5">{l}</p></div>
          ))}
        </div>
        <Section title="Monthly spending limit">
          <p className="text-xs text-white/40 mb-3">Optional. Adds a progress ring on your spending page.</p>
          <div className="flex items-center gap-2"><span className="text-white/50">₹</span>
            <input className="field" type="number" inputMode="decimal" placeholder="No limit" value={profile.budget || ''} onChange={(e) => setProfile({ ...profile, budget: +e.target.value || 0 })} /></div>
        </Section>
        <div>
          <button onClick={exportData} className="row w-full text-sm"><span className="flex-1 text-left">Export my data</span><span className="text-white/35">JSON</span></button>
          <button onClick={() => setLearned({})} className="row w-full text-sm"><span className="flex-1 text-left">Reset learned categories</span><span className="text-white/35">{Object.keys(learned).length}</span></button>
          <button onClick={() => { if (confirm('Delete all expenses, assets and transactions?')) { setExpenses([]); setAssets([]); setInvTxs([]); setLearned({}) } }}
            className="row w-full text-sm" style={{ color: BAD }}><span className="flex-1 text-left">Clear all data</span><span>›</span></button>
        </div>
        <p className="text-[11px] text-white/25 text-center">Everything is stored privately on this device.</p>
      </div>
    </div>
  )
}
