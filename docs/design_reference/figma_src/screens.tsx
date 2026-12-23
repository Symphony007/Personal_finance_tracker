import { useEffect, useRef, useState } from 'react'
import { LogoMark, CountUp, Avatar, BackBar, Button, CAT_ICON, Card, CategoryBar, Chip, DailyBars, Empty, Icon, MonthSwitcher, Money, Segmented, SkeletonRow, Toggle, TextInput, TxRow, inr, inrAuto, type Tx, type TxType } from './ui'

/* ---------- month data ---------- */
export const MONTHS = [
  { short: 'Oct', title: 'October', days: 31, start: 3, today: 31 },
  { short: 'Nov', title: 'November', days: 30, start: 1, today: 14 },
]
export function monthData(mi: number, kind: 'spent' | 'received') {
  const m = MONTHS[mi]
  return Array.from({ length: m.days }, (_, i) => {
    const d = i + 1
    if (d < m.start || d > m.today) return 0
    if (kind === 'received') return mi === 0 ? (d === 28 ? 82000 : d === 12 ? 1500 : 0) : d === 13 ? 85000 : d === 12 ? 1299 : 0
    return Math.round((180 + 1100 * Math.abs(Math.sin(d * 1.7 + mi))) / 10) * 10 + (d % 5 === 0 ? 1800 : 0)
  })
}
const sum = (a: number[]) => a.reduce((x, y) => x + y, 0)
export const totals = (mi: number) => {
  const s = sum(monthData(mi, 'spent')), r = sum(monthData(mi, 'received'))
  return { s, r, n: r - s }
}

/* ---------- Splash ---------- */
export function Splash({ onDone }: { onDone: () => void }) {
  useEffect(() => { const t = setTimeout(onDone, 2600); return () => clearTimeout(t) }, [onDone])
  return (
    <button onClick={onDone} className="absolute inset-0 flex flex-col items-center justify-center">
      <div className="a-rise"><LogoMark size={84} /></div>
      <div className="a-rise mt-7 font-serif text-[60px] leading-none tracking-[-0.01em]" style={{ animationDelay: '0.5s' }}>Koshya</div>
      <div className="a-rise mt-4 text-[15px] text-text-secondary" style={{ animationDelay: '0.9s' }}>Your money, quietly in order.</div>
    </button>
  )
}

/* ---------- Onboarding ---------- */
const Layers = ({ v }: { v: number }) => {
  const box = 'absolute rounded-[28px]'
  if (v === 0)
    return (<div className="relative h-[220px] w-[260px]"><div className={`${box} left-0 top-[60px] h-[150px] w-[200px] bg-silver/50`} /><div className={`${box} left-[28px] top-[34px] h-[150px] w-[200px] bg-silver`} /><div className={`${box} left-[56px] top-[8px] h-[150px] w-[200px] bg-ink`} /><div className="absolute left-[84px] top-[44px] h-3 w-24 rounded-full bg-white/90" /><div className="absolute left-[84px] top-[68px] h-3 w-14 rounded-full bg-white/40" /></div>)
  if (v === 1)
    return (<div className="relative h-[220px] w-[260px]"><div className={`${box} left-0 top-[10px] h-[96px] w-[220px] bg-surface border border-hairline`} /><div className="absolute left-5 top-[48px] h-3 w-28 rounded-full bg-ink" /><div className="absolute right-[56px] top-[48px] h-3 w-10 rounded-full bg-received" /><div className={`${box} left-[40px] top-[118px] h-[96px] w-[220px] bg-silver`} /><div className="absolute left-[60px] top-[156px] h-3 w-28 rounded-full bg-white/80" /></div>)
  return (<div className="relative h-[220px] w-[260px]"><div className={`${box} left-[20px] top-0 h-[210px] w-[220px] bg-silver/40`} /><div className={`${box} left-[44px] top-[24px] h-[162px] w-[172px] bg-silver`} /><div className={`${box} left-[68px] top-[48px] h-[114px] w-[124px] bg-ink`} /><div className="absolute left-[110px] top-[84px] flex h-10 w-10 items-center justify-center rounded-full bg-white/15 text-white"><Icon name="lock" size={22} /></div></div>)
}
const SLIDES = [
  ['Record in seconds', 'Amount, a few words, done. Categories follow quietly.'],
  ['Spent and received, never mixed', 'Money out, money in and your own transfers stay clearly apart.'],
  ['Private by design', 'No account, no cloud. Everything stays on this phone.'],
]
export function Onboarding({ onDone }: { onDone: () => void }) {
  const [i, setI] = useState(0)
  const ref = useRef<HTMLDivElement>(null)
  const go = (n: number) => ref.current?.scrollTo({ left: n * 393, behavior: 'smooth' })
  return (
    <div className="absolute inset-0 flex flex-col pb-[34px] pt-[54px]">
      <div className="flex h-12 justify-end px-5"><button onClick={onDone} className="h-11 px-3 text-[15px] font-medium text-text-secondary">Skip</button></div>
      <div ref={ref} onScroll={(e) => setI(Math.round(e.currentTarget.scrollLeft / 393))} className="noscroll flex flex-1 snap-x snap-mandatory overflow-x-auto">
        {SLIDES.map(([h, b], k) => (
          <div key={k} className="flex w-[393px] shrink-0 snap-center flex-col px-5">
            <div className={`flex flex-1 items-center justify-center transition-all duration-700 ${k === i ? 'scale-100 opacity-100' : 'scale-90 opacity-0'}`}><Layers v={k} /></div>
            <div className={`transition-all duration-700 delay-100 ${k === i ? 'translate-x-0 opacity-100' : 'translate-x-6 opacity-0'}`}>
              <h1 className="font-serif text-[44px] leading-[1.05]">{h}</h1>
              <p className="mt-3 text-[16px] text-text-secondary">{b}</p>
            </div>
          </div>
        ))}
      </div>
      <div className="flex items-center justify-between px-5 pt-6">
        <div className="flex gap-2">{SLIDES.map((_, k) => <span key={k} className={`h-2 rounded-full transition-all duration-500 ${k === i ? 'w-6 bg-ink' : 'w-2 bg-silver'}`} />)}</div>
        <Button className="w-[120px]" onClick={() => (i < 2 ? go(i + 1) : onDone())}>{i < 2 ? 'Next' : 'Continue'}</Button>
      </div>
    </div>
  )
}

/* ---------- Profile ---------- */
export function Profile({ name, setName, onDone }: { name: string; setName: (s: string) => void; onDone: () => void }) {
  const [lock, setLock] = useState(false)
  return (
    <div className="absolute inset-0 flex flex-col px-5 pb-[34px] pt-[54px]">
      <h1 className="mt-6 font-serif text-[44px] leading-[1.05]">Make it yours</h1>
      <p className="mt-2 text-[16px] text-text-secondary">Just a name. You can change it any time.</p>
      <div className="mt-8 flex justify-center"><Avatar name={name} size={88} /></div>
      <div className="mt-8 text-[13px] font-medium text-text-secondary">Your name</div>
      <TextInput value={name} onChange={setName} placeholder="e.g. Aarav" className="mt-2" />
      <Card className="mt-4 flex items-center gap-3 py-3">
        <span className="flex h-11 w-11 items-center justify-center rounded-full bg-surface-2"><Icon name="lock" /></span>
        <div className="flex-1 text-[15px] font-medium leading-5">Lock Koshya with biometrics or PIN<div className="text-[13px] font-normal text-text-secondary">Optional</div></div>
        <Toggle on={lock} onChange={setLock} />
      </Card>
      <div className="mt-4 flex items-center gap-2 text-[13px] text-text-secondary"><Icon name="shield" size={16} />No account needed. Your data stays on this phone.</div>
      <div className="flex-1" />
      <Button className="w-full" onClick={onDone}>Get started</Button>
    </div>
  )
}

/* ---------- Scroll wrapper ---------- */
const Scroll = ({ children }: { children: React.ReactNode }) => (
  <div className="noscroll stagger absolute inset-0 overflow-y-auto px-5 pb-[140px] pt-[54px]">{children}</div>
)

/* ---------- Home ---------- */
function Spark({ data, label }: { data: number[]; label: string }) {
  const [sel, setSel] = useState<number | null>(null)
  let acc = 0
  const cum = data.map((v) => (acc += v))
  const last = data.reduce((l, v, i) => (v ? i : l), 0)
  const pts = cum.slice(0, last + 1)
  const proj = last > 0 && last < data.length - 1 ? (cum[last] / (last + 1)) * data.length : cum[last]
  const max = Math.max(...cum, proj, 1)
  const W = 353, H = 64
  const px = (i: number) => (i / (data.length - 1)) * W
  const py = (v: number) => H - 6 - (v / max) * (H - 14)
  const line = pts.map((v, i) => `${i ? 'L' : 'M'}${px(i)},${py(v)}`).join(' ')
  const i = sel ?? last
  const move = (e: React.PointerEvent<HTMLDivElement>) => {
    const r = e.currentTarget.getBoundingClientRect()
    setSel(Math.max(0, Math.min(last, Math.round(((e.clientX - r.left) / r.width) * (data.length - 1)))))
  }
  return (
    <div className="relative mt-4 touch-none select-none" onPointerMove={move} onPointerDown={move} onPointerLeave={() => setSel(null)} onPointerUp={() => setSel(null)}>
      <div className={`tnum absolute -top-1 text-[12px] font-medium text-text-secondary transition-opacity duration-300 ${sel === null ? 'opacity-0' : 'opacity-100'}`} style={{ left: `${Math.min(Math.max((px(i) / W) * 100, 18), 82)}%`, transform: 'translateX(-50%)' }}>{i + 1} {label} · {inr(cum[i])}</div>
      <svg viewBox={`0 0 ${W} ${H}`} className="mt-4 block w-full overflow-visible text-ink" height={H}>
        <defs><linearGradient id="sg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor="currentColor" stopOpacity=".14" /><stop offset="1" stopColor="currentColor" stopOpacity="0" /></linearGradient></defs>
        <path d={`${line} L${px(last)},${H} L0,${H} Z`} fill="url(#sg)" className="a-fade" />
        <path d={line} pathLength={1} fill="none" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round" className="a-draw" />
        {last < data.length - 1 && <path d={`M${px(last)},${py(cum[last])} L${px(data.length - 1)},${py(proj)}`} stroke="currentColor" strokeOpacity=".35" strokeWidth="1.5" strokeDasharray="1.5 5" strokeLinecap="round" fill="none" className="a-fade" style={{ animationDelay: '1s' }} />}
        {sel !== null && <line x1={px(i)} x2={px(i)} y1="0" y2={H} stroke="currentColor" strokeOpacity=".2" strokeDasharray="2 3" />}
        <circle cx={px(i)} cy={py(cum[i])} r="4" fill="currentColor" style={{ transition: 'cx .12s, cy .12s' }} />
        <circle cx={px(i)} cy={py(cum[i])} r="9" fill="currentColor" opacity=".16" className={sel === null ? 'a-ping' : ''} />
      </svg>
    </div>
  )
}

export function Home({ name, txs, mi, setMi, review, onAdd, onOpen, onTx, onViewAll }: { name: string; txs: Tx[]; mi: number; setMi: (n: number) => void; review: number; onAdd: (m: TxType) => void; onOpen: () => void; onTx: (id: number) => void; onViewAll: () => void }) {
  const t = totals(mi)
  const m = MONTHS[mi]
  return (
    <Scroll>
      <div className="flex h-14 items-center justify-between">
        <div><div className="text-[13px] text-text-secondary">Good evening</div><div className="font-serif text-[32px] leading-[1.05]">{name || 'there'}</div></div>
        <div className="rounded-full p-[3px] shadow-[0_0_0_.5px_var(--hairline),0_6px_16px_-6px_rgba(0,0,0,.25)]"><Avatar name={name} size={40} /></div>
      </div>
      <div className="relative mt-6">
        <div className="relative flex items-center justify-between">
          <div className="text-[13px] text-text-secondary">Spent in {m.title}</div>
          <div className="flex gap-1">
            <button aria-label="Previous month" disabled={mi === 0} onClick={() => setMi(mi - 1)} className="flex h-8 w-8 items-center justify-center rounded-full text-ink hover:bg-ink/5 disabled:opacity-25"><Icon name="left" size={18} /></button>
            <button aria-label="Next month" disabled={mi === MONTHS.length - 1} onClick={() => setMi(mi + 1)} className="flex h-8 w-8 items-center justify-center rounded-full text-ink hover:bg-ink/5 disabled:opacity-25"><Icon name="right" size={18} /></button>
          </div>
        </div>
        <div className="tnum relative mt-1 font-serif text-[76px] leading-none tracking-[-0.03em]"><CountUp to={t.s} format={inr} /></div>
        <div className="mt-3 flex items-center gap-2 text-[13px] text-text-secondary">
          {mi > 0 ? (() => { const prev = monthData(0, 'spent').slice(0, m.today).reduce((x, y) => x + y, 0); const p = Math.round(((t.s - prev) / prev) * 100); return <span className={`inline-flex items-center gap-1 rounded-full px-2.5 py-1 font-medium ${p <= 0 ? 'bg-received/10 text-received' : 'bg-destructive/10 text-destructive'}`}><Icon name={p <= 0 ? 'down_left' : 'up_right'} size={13} sw={2.2} />{Math.abs(p)}% vs Oct</span> })() : <span className="rounded-full bg-surface-2 px-2.5 py-1 font-medium">First month</span>}
          <span className="tnum">{inr(Math.round(t.s / m.today))} a day</span>
        </div>
        <Spark key={'s' + mi} data={monthData(mi, 'spent')} label={m.short} />
        <div className="relative mt-6 flex gap-10">
          <div className="flex-1"><div className="text-[12px] text-text-secondary">Received</div><div className="tnum mt-0.5 text-[18px] font-medium text-received">+<CountUp to={t.r} format={inr} /></div></div>
          <div className="flex-1"><div className="text-[12px] text-text-secondary">Net</div><div className="tnum mt-0.5 text-[18px] font-medium">{t.n < 0 ? '−' : '+'}<CountUp to={Math.abs(t.n)} format={inr} /></div></div>
        </div>
      </div>
      <div className="mt-7 flex gap-2">
        {([['Expense', 'up_right', 'spent'], ['Income', 'down_left', 'received'], ['Transfer', 'swap', 'transfer']] as const).map(([l, ic, md]) => (
          <button key={l} onClick={() => onAdd(md)} className="tabbar-glass flex h-11 flex-1 items-center justify-center gap-1.5 rounded-full text-[14px] font-medium"><Icon name={ic} size={16} />{l}</button>
        ))}
      </div>
      {review > 0 && (
        <button onClick={onOpen} className="mt-6 flex w-full items-center gap-3 border-y border-hairline py-4 text-left">
          <span className="flex h-10 w-10 items-center justify-center rounded-full bg-surface-2"><Icon name="inbox" size={20} /></span>
          <span className="flex-1 text-[15px] font-semibold leading-5">{review} to review<span className="block text-[13px] font-normal text-text-secondary">Detected items need your input</span></span>
          <Icon name="right" className="text-text-secondary" />
        </button>
      )}
      <div className="mb-3 mt-8 flex items-center justify-between"><h2 className="text-[20px] font-semibold">Recent</h2><button onClick={onViewAll} className="h-11 text-[15px] font-medium text-text-secondary">View all</button></div>
      <Card className="overflow-hidden">{txs.slice(0, 5).map((x, i) => <TxRow key={x.id} t={x} last={i === 4} onClick={() => onTx(x.id)} />)}</Card>
    </Scroll>
  )
}

/* ---------- Detail ---------- */
export function Detail({ t, onBack, onEdit, onDelete, onCat }: { t: Tx; onBack: () => void; onEdit: () => void; onDelete: () => void; onCat: () => void }) {
  const kind = t.type === 'spent' ? 'Spent' : t.type === 'received' ? (t.refund ? 'Refund received' : 'Received') : 'Transfer'
  const rows: [string, React.ReactNode][] = [
    ['Date', t.day === 'Today' ? 'Today, 14 Nov' : t.day === 'Yesterday' ? 'Yesterday, 13 Nov' : t.day],
    ['Payment method', t.pay],
    ...(t.type === 'transfer' ? ([['Accounts', `${t.from} → ${t.to}`]] as [string, string][]) : []),
    ...(t.refund ? ([['Linked to', `${t.refund} order`]] as [string, string][]) : []),
    ...(t.type !== 'transfer' ? ([['Category', <button key="c" onClick={onCat}><Chip selected={!!t.cat}>{t.cat ?? 'Needs category'}</Chip></button>]] as [string, React.ReactNode][]) : []),
    ['Note', t.note ?? 'No note'],
  ]
  return (
    <Scroll>
      <BackBar title="Transaction" onBack={onBack} />
      <div className="mt-6 text-[15px] text-text-secondary">{kind} · {t.title}</div>
      <div className="mt-1"><Money v={t.amt} type={t.type} size={48} dec /></div>
      <div className="mt-3 inline-flex items-center gap-1.5 rounded-full bg-surface px-3 py-1.5 text-[13px] font-medium"><Icon name="check" size={14} />Confirmed</div>
      <Card className="mt-6">
        {rows.map(([k, v], i) => (
          <div key={k} className={`flex min-h-14 items-center justify-between gap-4 py-2 ${i ? 'border-t border-hairline' : ''}`}>
            <span className="text-[15px] text-text-secondary">{k}</span><span className="text-right text-[15px] font-medium">{v}</span>
          </div>
        ))}
      </Card>
      <div className="mt-6 flex gap-3">
        <Button variant="secondary" className="flex-1" icon="pencil" onClick={onEdit}>Edit</Button>
        <Button variant="destructive" className="flex-1" icon="trash" onClick={onDelete}>Delete</Button>
      </div>
    </Scroll>
  )
}

/* ---------- Activity ---------- */
type Filter = 'all' | TxType
export function Activity({ txs, onTx, loading, onAdd }: { txs: Tx[]; onTx: (id: number) => void; loading: boolean; onAdd: () => void }) {
  const [q, setQ] = useState('')
  const [f, setF] = useState<Filter>('all')
  const list = txs.filter((t) => (f === 'all' || t.type === f) && (`${t.title} ${t.cat ?? ''}`.toLowerCase().includes(q.toLowerCase())))
  const groups = ['Today', 'Yesterday', '12 Nov', '10 Nov'].map((d) => [d, list.filter((t) => t.day === d)] as const).filter(([, a]) => a.length)
  return (
    <div className="absolute inset-0 flex flex-col pt-[54px]">
      <div className="px-5">
        <h1 className="flex h-14 items-center text-[34px] font-semibold tracking-[-0.025em]">Activity</h1>
        <TextInput value={q} onChange={setQ} placeholder="Search transactions" icon="search" className="mt-2" />
        <div className="mt-3"><Segmented<Filter> value={f} onChange={setF} options={[{ id: 'all', label: 'All' }, { id: 'spent', label: 'Spent' }, { id: 'received', label: 'Received' }, { id: 'transfer', label: 'Transfers' }]} /></div>
      </div>
      <div className="noscroll mt-2 min-h-0 flex-1 overflow-y-auto px-5 pb-[140px]">
        {loading ? (
          <Card className="mt-3 overflow-hidden">{[0, 1, 2, 3, 4, 5].map((k) => <SkeletonRow key={k} />)}</Card>
        ) : groups.length === 0 ? (
          <Empty icon="search" title="Nothing here" body="No transactions match this search or filter." action={<Button variant="secondary" onClick={() => { setQ(''); setF('all') }}>Clear filters</Button>} />
        ) : (
          groups.map(([d, a]) => (
            <div key={d + f} className="a-screen">
              <div className="sticky top-0 z-10 -mx-5 bg-canvas/60 px-5 py-2.5 backdrop-blur-xl text-[13px] font-medium text-text-secondary">{d}</div>
              <Card className="overflow-hidden">{a.map((t, i) => <TxRow key={t.id} t={t} last={i === a.length - 1} onClick={() => onTx(t.id)} />)}</Card>
            </div>
          ))
        )}
      </div>
    </div>
  )
}

/* ---------- Insights ---------- */
export function Insights({ mi, setMi }: { mi: number; setMi: (n: number) => void }) {
  const [kind, setKind] = useState<'spent' | 'received'>('spent')
  const m = MONTHS[mi]
  const data = monthData(mi, kind)
  const [sel, setSel] = useState(m.today - 1)
  useEffect(() => setSel(MONTHS[mi].today - 1), [mi])
  const t = totals(mi)
  const cats = [['Food & Dining', 32], ['Groceries', 24], ['Transport', 14], ['Shopping', 12], ['Bills', 10], ['Health', 8]] as const
  return (
    <Scroll>
      <h1 className="flex h-14 items-center text-[34px] font-semibold tracking-[-0.025em]">Insights</h1>
      <div className="mt-2"><MonthSwitcher title={m.title} prevDisabled={mi === 0} nextDisabled={mi === MONTHS.length - 1} onPrev={() => setMi(mi - 1)} onNext={() => setMi(mi + 1)} /></div>
      {mi === 0 && <div className="mt-2 text-center text-[13px] text-text-secondary">Your first record: 3 Oct</div>}
      <div className="mt-4"><Segmented value={kind} onChange={setKind} options={[{ id: 'spent', label: 'Spent' }, { id: 'received', label: 'Received' }]} /></div>
      <Card className="mt-6 border-t border-hairline pt-5">
        <div className="text-[13px] text-text-secondary">{sel + 1} {m.short} · {kind === 'spent' ? 'Spent' : 'Received'}</div>
        <div className={`tnum text-[34px] font-semibold tracking-[-0.025em] ${kind === 'received' && data[sel] ? 'text-received' : ''}`}>{kind === 'received' && data[sel] ? '+' : kind === 'spent' && data[sel] ? '−' : ''}{inrAuto(data[sel])}</div>
        <DailyBars data={data} selected={sel} onSelect={setSel} month={m.short} future={m.today} />
      </Card>
      <div className="mt-6 grid grid-cols-3 gap-2">
        {[['Spent', `−${inr(t.s)}`, ''], ['Received', `+${inr(t.r)}`, 'text-received'], ['Net', `${t.n < 0 ? '−' : '+'}${inr(Math.abs(t.n))}`, '']].map(([l, v, c]) => (
          <div key={l} className="border-l border-hairline pl-3 first:border-0 first:pl-0"><div className="text-[13px] text-text-secondary">{l}</div><div className={`tnum mt-1 text-[16px] font-semibold ${c}`}>{v}</div></div>
        ))}
      </div>
      <h2 className="mb-1 mt-8 text-[20px] font-semibold">By category</h2>
      <Card className="py-1">{cats.map(([n, p]) => <CategoryBar key={n} name={n} pct={p} amount={Math.round((t.s * p) / 100)} />)}</Card>
      <Card className="mt-6 border-t border-hairline pt-5">
        <div className="text-[13px] text-text-secondary">Small spends</div>
        <div className="mt-1 text-[16px] font-semibold">Transactions under ₹50: 23 this month, ₹680 total</div>
        <div className="mt-1 text-[15px] text-text-secondary">Small purchases add up. Here is what they are.</div>
        <Button variant="secondary" className="mt-3 h-11 w-full text-[15px]">See small spends</Button>
      </Card>
      <Card className="mt-6 flex items-start gap-3 border-t border-hairline pt-5">
        <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-surface-2"><Icon name="sparkle" size={18} /></span>
        <div><div className="text-[16px] font-semibold">Food & Dining is up 18% on last month</div><div className="mt-1 text-[13px] text-text-secondary">Compared with the same days in October.</div></div>
      </Card>
    </Scroll>
  )
}

/* ---------- Review inbox ---------- */
export type Detected = { id: number; title: string; amt: number; src: string; pick: string }
export function Review({ items, onBack, onConfirm, onDismiss }: { items: Detected[]; onBack: () => void; onConfirm: (d: Detected, cat: string) => void; onDismiss: (id: number) => void }) {
  const [picks, setPicks] = useState<Record<number, string>>({})
  return (
    <Scroll>
      <BackBar title="Review inbox" onBack={onBack} />
      <p className="mt-2 text-[15px] text-text-secondary">Found on this phone. Nothing is saved until you confirm.</p>
      {items.length === 0 ? <Empty icon="check" title="All caught up" body="New detected items will wait here for you." /> : items.map((d) => {
        const sel = picks[d.id] ?? d.pick
        return (
          <Card key={d.id} className="mt-6 py-4">
            <div className="flex items-start justify-between"><div><div className="text-[16px] font-semibold">{d.title}</div><div className="text-[13px] text-text-secondary">{d.src}</div></div><Money v={d.amt} type="spent" /></div>
            <div className="noscroll -mx-4 mt-3 flex gap-2 overflow-x-auto px-4">
              {['Food & Dining', 'Shopping', 'Transport', 'Bills', 'Groceries'].map((c) => <Chip key={c} suggested={c === d.pick} selected={sel === c} onClick={() => setPicks({ ...picks, [d.id]: c })}>{c}</Chip>)}
            </div>
            <div className="mt-4 flex gap-2">
              <Button className="h-11 flex-1 text-[15px]" onClick={() => onConfirm(d, sel)}>Confirm</Button>
              <Button variant="secondary" className="h-11 flex-1 text-[15px]" onClick={() => onDismiss(d.id)}>Dismiss</Button>
            </div>
          </Card>
        )
      })}
    </Scroll>
  )
}

/* ---------- More & Categories ---------- */
export function More({ name, onNav, toast, onReplay, dark, setDark }: { dark: boolean; setDark: (v: boolean) => void; name: string; onNav: (r: string) => void; toast: (m: string) => void; onReplay: () => void }) {
  const [lock, setLock] = useState(false)
  const R = ({ icon, label, onClick, right, last }: { icon: string; label: string; onClick?: () => void; right?: React.ReactNode; last?: boolean }) => (
    <div role="button" tabIndex={0} onClick={onClick} className={`flex min-h-14 w-full cursor-pointer items-center gap-3 text-left ${last ? '' : 'border-b border-hairline'}`}>
      <Icon name={icon} size={20} className="text-text-secondary" /><span className="flex-1 text-[16px]">{label}</span>{right ?? <Icon name="right" size={18} className="text-text-secondary" />}
    </div>
  )
  return (
    <Scroll>
      <h1 className="flex h-14 items-center text-[34px] font-semibold tracking-[-0.025em]">More</h1>
      <Card className="mt-2 flex items-center gap-3 py-3"><Avatar name={name} size={52} /><div><div className="text-[18px] font-semibold">{name || 'You'}</div><div className="text-[13px] text-text-secondary">Stored only on this phone</div></div></Card>
      <div className="mb-2 mt-6 text-[13px] font-medium text-text-secondary">Manage</div>
      <Card className="overflow-hidden">
        <R icon="inbox" label="Review inbox" onClick={() => onNav('review')} />
        <R icon="tag" label="Categories" onClick={() => onNav('cats')} />
        <R icon="bank" label="Accounts" onClick={() => toast('Accounts: HDFC, SBI, Cash')} last />
      </Card>
      <div className="mb-2 mt-6 text-[13px] font-medium text-text-secondary">Privacy & data</div>
      <Card className="overflow-hidden">
        <R icon="lock" label="App lock" right={<Toggle on={lock} onChange={setLock} />} />
        <R icon="sparkle" label="Dark mode" right={<Toggle on={dark} onChange={setDark} />} />
        <R icon="download" label="Export my data" onClick={() => toast('Exported to Files')} last />
      </Card>
      <div className="mb-2 mt-6 text-[13px] font-medium text-text-secondary">About</div>
      <Card className="overflow-hidden"><R icon="sparkle" label="Replay introduction" onClick={onReplay} last /></Card>
      <p className="mt-6 text-center text-[13px] text-text-secondary">Koshya 1.0 · Private, local-first</p>
    </Scroll>
  )
}

export function Categories({ saved, onBack }: { saved: string[]; onBack: () => void }) {
  return (
    <Scroll>
      <BackBar title="Categories" onBack={onBack} />
      {saved.length === 0 ? <Empty icon="tag" title="No categories yet" body="Categories appear as you add expenses." /> : (
        <Card className="mt-4 overflow-hidden">
          {saved.map((c, i) => (
            <div key={c} className={`flex h-14 items-center gap-3 px-4 ${i < saved.length - 1 ? 'border-b border-hairline' : ''}`}>
              <span className="flex h-10 w-10 items-center justify-center rounded-full bg-silver/60"><Icon name={CAT_ICON[c] || 'tag'} size={18} /></span><span className="text-[16px]">{c}</span>
            </div>
          ))}
        </Card>
      )}
    </Scroll>
  )
}
