import { useEffect, useRef, useState, type ReactNode } from 'react'

/* ---------- Icons (rounded 1.75 line set) ---------- */
const c = (x: number, y: number, r: number) =>
  `M${x} ${y}m-${r} 0a${r} ${r} 0 1 0 ${r * 2} 0a${r} ${r} 0 1 0 -${r * 2} 0`
const P: Record<string, string> = {
  plus: 'M5 12h14M12 5v14',
  home: 'M4 10.6 12 4l8 6.6V19a1.5 1.5 0 0 1-1.5 1.5H15V15H9v5.5H5.5A1.5 1.5 0 0 1 4 19z',
  list: 'M4 7h16M4 12h16M4 17h10',
  chart: 'M6.5 20v-8M12 20V5M17.5 20v-5',
  more: 'M5 12h.01M12 12h.01M19 12h.01',
  left: 'M15 18l-6-6 6-6',
  right: 'M9 18l6-6-6-6',
  down: 'M6 9l6 6 6-6',
  sparkle: 'M12 3l1.9 5.1L19 10l-5.1 1.9L12 17l-1.9-5.1L5 10l5.1-1.9zM19 16v4M17 18h4',
  swap: 'M16 3l4 4-4 4M20 7H4M8 21l-4-4 4-4M4 17h16',
  search: c(11, 11, 7) + 'M21 21l-4.3-4.3',
  utensils: 'M3 2v7a2 2 0 0 0 2 2h4a2 2 0 0 0 2-2V2M7 2v20M21 15V2a5 5 0 0 0-5 5v6a2 2 0 0 0 2 2h3zm0 0v7',
  car: 'M5 17h14v-5l-2-5H7l-2 5zM7 17v3M17 17v3M5 12h14',
  bag: 'M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4zM3 6h18M16 10a4 4 0 0 1-8 0',
  bolt: 'M13 2 3 14h9l-1 8 10-12h-9z',
  play: 'M6 4l14 8-14 8z',
  heart: 'M19 14c1.5-1.5 3-3.2 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.8 0-3 .5-4.5 2-1.5-1.5-2.7-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4 3 5.5l7 7z',
  cart: c(9, 21, 1) + c(20, 21, 1) + 'M1 1h4l2.7 13.4a2 2 0 0 0 2 1.6h9.7a2 2 0 0 0 2-1.6L23 6H6',
  wallet: 'M20 12V8H6a2 2 0 0 1 0-4h12v4M4 6v12a2 2 0 0 0 2 2h14v-4M18 12a2 2 0 0 0 0 4h4v-4z',
  x: 'M18 6 6 18M6 6l12 12',
  check: 'M20 6 9 17l-5-5',
  lock: 'M5 11h14a2 2 0 0 1 2 2v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-7a2 2 0 0 1 2-2zM7 11V7a5 5 0 0 1 10 0v4',
  calendar: 'M5 4h14a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2zM16 2v4M8 2v4M3 10h18',
  trash: 'M3 6h18M8 6V4h8v2M19 6l-1 14H6L5 6',
  pencil: 'M12 20h9M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z',
  down_left: 'M17 7 7 17M17 17H7V7',
  up_right: 'M7 17 17 7M7 7h10v10',
  inbox: 'M22 12h-6l-2 3h-4l-2-3H2M5.5 5h13L22 12v6a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2v-6z',
  user: 'M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2' + c(12, 7, 4),
  tag: 'M20.6 13.4 13.4 20.6a2 2 0 0 1-2.8 0L2 12V2h10l8.6 8.6a2 2 0 0 1 0 2.8zM7 7h.01',
  download: 'M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4M7 10l5 5 5-5M12 15V3',
  shield: 'M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z',
  backspace: 'M21 4H8l-7 8 7 8h13a2 2 0 0 0 2-2V6a2 2 0 0 0-2-2zM18 9l-6 6M12 9l6 6',
  bank: 'M3 21h18M5 21V10M9 21V10M15 21V10M19 21V10M2 10l10-7 10 7',
  repeat: 'M17 2l4 4-4 4M3 11V9a3 3 0 0 1 3-3h15M7 22l-4-4 4-4M21 13v2a3 3 0 0 1-3 3H3',
  gift: 'M20 12v10H4V12M2 7h20v5H2zM12 22V7M12 7H7.5a2.5 2.5 0 0 1 0-5C11 2 12 7 12 7zM12 7h4.5a2.5 2.5 0 0 0 0-5C13 2 12 7 12 7z',
  book: 'M4 19.5A2.5 2.5 0 0 1 6.5 17H20V2H6.5A2.5 2.5 0 0 0 4 4.5zM4 19.5V22h16v-5',
  plane: 'M17.8 19.2 16 11l3.5-3.5a2.1 2.1 0 0 0-3-3L13 8 4.8 6.2 3 8l6 3-3 3-3-.5L2 15l4 2 2 4 1.5-1-.5-3 3-3 3 6z',
  coin: c(12, 12, 9) + 'M12 7v10M9.5 9.5h4a1.5 1.5 0 0 1 0 3h-3a1.5 1.5 0 0 0 0 3h4',
  sliders: 'M4 21v-7M4 10V3M12 21v-9M12 8V3M20 21v-5M20 12V3M1 14h6M9 8h6M17 16h6',
}
export function Icon({ name, size = 20, className = '', sw = 1.75, duo }: { name: string; size?: number; className?: string; sw?: number; duo?: boolean }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={sw} strokeLinecap="round" strokeLinejoin="round" className={className} aria-hidden>
      {duo && <path d={P[name] || P.tag} fill="currentColor" fillOpacity=".16" stroke="none" />}
      <path d={P[name] || P.tag} />
    </svg>
  )
}

/* ---------- Format & data ---------- */
export const inr = (n: number, dec = false) => {
  const s = n.toLocaleString('en-IN', { minimumFractionDigits: dec ? 2 : 0, maximumFractionDigits: dec ? 2 : 0 })
  return '₹' + s
}
export const inrAuto = (n: number) => inr(n, n % 1 !== 0)

export type TxType = 'spent' | 'received' | 'transfer'
export type Tx = { id: number; title: string; amt: number; type: TxType; cat: string | null; pay: 'Cash' | 'UPI'; day: string; note?: string; refund?: string; from?: string; to?: string }

export const CAT_ICON: Record<string, string> = {
  'Food & Dining': 'utensils', Groceries: 'cart', Transport: 'car', Shopping: 'bag', Bills: 'bolt', Health: 'heart',
  Entertainment: 'play', Travel: 'plane', Education: 'book', Gifts: 'gift', Salary: 'coin', Refund: 'repeat', Interest: 'bank', Other: 'tag',
}
export const CAT_HUE: Record<string, string> = {
  'Food & Dining': '#e8743b', Groceries: '#2fa85a', Transport: '#3b82f6', Shopping: '#d6559b', Bills: '#d9a000', Health: '#ee4b4b',
  Entertainment: '#8b5cf6', Travel: '#0ea5b7', Education: '#6366f1', Gifts: '#ec4899', Salary: '#14924f', Refund: '#14924f', Interest: '#0ea5b7', Other: '#7a7f87',
}
export const DEFAULT_SAVED = ['Food & Dining', 'Groceries', 'Transport', 'Shopping', 'Bills']
export const ALL_SPENT = ['Food & Dining', 'Groceries', 'Transport', 'Shopping', 'Bills', 'Health', 'Entertainment', 'Travel', 'Education', 'Gifts']
export const RECEIVED_CATS = ['Salary', 'Refund', 'Interest', 'Gifts', 'Other']
export const ACCOUNTS = ['HDFC Savings', 'Cash wallet', 'SBI Salary']

const KW: [RegExp, string][] = [
  [/dinner|lunch|breakfast|coffee|food|swiggy|zomato|cafe|biryani|chai|pizza/i, 'Food & Dining'],
  [/grocer|bigbasket|vegetable|milk|blinkit|zepto/i, 'Groceries'],
  [/uber|ola|auto|metro|petrol|fuel|cab|bus/i, 'Transport'],
  [/amazon|myntra|shirt|shoes|flipkart|clothes/i, 'Shopping'],
  [/recharge|electric|bill|wifi|rent|gas/i, 'Bills'],
  [/doctor|medicine|pharmacy|clinic/i, 'Health'],
  [/movie|netflix|spotify|concert/i, 'Entertainment'],
]
export const suggest = (d: string) => (d.trim().length < 3 ? null : KW.find(([r]) => r.test(d))?.[1] ?? null)

export const INITIAL_TX: Tx[] = [
  { id: 1, title: 'Blue Tokai Coffee', amt: 340, type: 'spent', cat: 'Food & Dining', pay: 'UPI', day: 'Today', note: 'Morning flat white' },
  { id: 2, title: 'Uber to office', amt: 218, type: 'spent', cat: 'Transport', pay: 'UPI', day: 'Today' },
  { id: 3, title: 'Paid to R. Menon', amt: 1150, type: 'spent', cat: null, pay: 'UPI', day: 'Today' },
  { id: 4, title: 'Salary, Acme Pvt Ltd', amt: 85000, type: 'received', cat: 'Salary', pay: 'UPI', day: 'Yesterday' },
  { id: 5, title: 'BigBasket order', amt: 2486.5, type: 'spent', cat: 'Groceries', pay: 'UPI', day: 'Yesterday' },
  { id: 6, title: 'Move to cash', amt: 5000, type: 'transfer', cat: null, pay: 'Cash', day: 'Yesterday', from: 'HDFC Savings', to: 'Cash wallet' },
  { id: 7, title: 'Amazon refund', amt: 1299, type: 'received', cat: 'Shopping', pay: 'UPI', day: '12 Nov', refund: 'Amazon' },
  { id: 8, title: 'Jio recharge', amt: 799, type: 'spent', cat: 'Bills', pay: 'UPI', day: '12 Nov' },
  { id: 9, title: 'Auto rickshaw', amt: 40, type: 'spent', cat: 'Transport', pay: 'Cash', day: '12 Nov' },
  { id: 10, title: 'Dinner at Barbeque Nation', amt: 3240, type: 'spent', cat: 'Food & Dining', pay: 'UPI', day: '10 Nov' },
]

export const view = { scale: 1 }

/* animated number: eases to the target whenever it changes */
export function CountUp({ to, format }: { to: number; format: (n: number) => string }) {
  const [v, setV] = useState(0)
  const from = useRef(0)
  useEffect(() => {
    const a = from.current, t0 = performance.now(), D = 900
    let raf = 0
    const step = (t: number) => {
      const p = Math.min(1, (t - t0) / D), e = 1 - Math.pow(1 - p, 4)
      const cur = a + (to - a) * e
      setV(cur); from.current = cur
      if (p < 1) raf = requestAnimationFrame(step)
    }
    raf = requestAnimationFrame(step)
    return () => cancelAnimationFrame(raf)
  }, [to])
  return <>{format(Math.round(v))}</>
}

/* ---------- Primitives ---------- */
export function Button({ variant = 'primary', children, onClick, disabled, className = '', icon }: { variant?: 'primary' | 'secondary' | 'ghost' | 'destructive'; children: ReactNode; onClick?: () => void; disabled?: boolean; className?: string; icon?: string }) {
  const v = {
    primary: 'btn-ink text-on-ink',
    secondary: 'bg-surface-2 text-ink',
    ghost: 'bg-transparent text-ink',
    destructive: 'bg-destructive text-white',
  }[variant]
  return (
    <button disabled={disabled} onClick={onClick} className={`h-[52px] rounded-full px-6 text-[16px] font-medium flex items-center justify-center gap-2 transition active:scale-[0.98] ${disabled ? 'bg-silver text-on-ink' : v} ${className}`}>
      {icon && <Icon name={icon} size={18} />}
      {children}
    </button>
  )
}

export function Chip({ children, selected, suggested, muted, onClick, icon }: { children: ReactNode; selected?: boolean; suggested?: boolean; muted?: boolean; onClick?: () => void; icon?: string }) {
  return (
    <button onClick={onClick} className={`h-11 shrink-0 rounded-full px-4 text-[15px] font-medium flex items-center gap-1.5 hover:brightness-95 ${selected ? 'bg-ink text-on-ink' : muted ? 'bg-surface-2 text-text-secondary border border-dashed border-silver' : 'bg-surface-2 text-ink'}`}>
      {(suggested || icon) && <Icon name={suggested ? 'sparkle' : icon!} size={16} />}
      {children}
    </button>
  )
}

export function Segmented<T extends string>({ options, value, onChange }: { options: { id: T; label: string }[]; value: T; onChange: (v: T) => void }) {
  const idx = Math.max(0, options.findIndex((o) => o.id === value))
  return (
    <div className="relative flex h-11 rounded-full bg-surface-2 p-1">
      <span className="absolute left-1 top-1 h-9 rounded-full bg-[var(--thumb)] shadow-[0_2px_8px_rgba(0,0,0,.12),0_0_0_.5px_rgba(0,0,0,.04)] transition-transform duration-500 ease-[cubic-bezier(.32,.72,0,1)]" style={{ width: `calc((100% - 8px) / ${options.length})`, transform: `translateX(${idx * 100}%)` }} />
      {options.map((o) => (
        <button key={o.id} onClick={() => onChange(o.id)} className={`relative z-10 flex-1 rounded-full text-[14px] font-medium transition-colors duration-300 ${value === o.id ? 'text-ink' : 'text-text-secondary'}`}>
          {o.label}
        </button>
      ))}
    </div>
  )
}

export function Toggle({ on, onChange }: { on: boolean; onChange: (v: boolean) => void }) {
  return (
    <button role="switch" aria-checked={on} onClick={() => onChange(!on)} className={`relative h-8 w-[52px] shrink-0 rounded-full transition ${on ? 'bg-ink' : 'bg-silver'}`}>
      <span className={`absolute top-1 h-6 w-6 rounded-full bg-white transition-all ${on ? 'left-[24px]' : 'left-1'}`} />
    </button>
  )
}

export const Card = ({ children, className = '' }: { children: ReactNode; className?: string }) => (
  <div className={`${className}`}>{children}</div>
)

export function TextInput({ value, onChange, placeholder, icon, className = '', autoFocus }: { value: string; onChange: (v: string) => void; placeholder?: string; icon?: string; className?: string; autoFocus?: boolean }) {
  return (
    <label className={`flex h-[52px] items-center gap-2 rounded-[16px] bg-surface-2 px-4 ${className}`}>
      {icon && <Icon name={icon} size={18} className="text-text-secondary" />}
      <input autoFocus={autoFocus} value={value} onChange={(e) => onChange(e.target.value)} placeholder={placeholder} className="h-full min-w-0 flex-1 bg-transparent text-[16px] outline-none" />
    </label>
  )
}

export function Avatar({ name, size = 40 }: { name: string; size?: number }) {
  return (
    <div style={{ width: size, height: size, fontSize: size * 0.42 }} className="flex shrink-0 items-center justify-center rounded-full bg-ink font-medium text-on-ink">
      {(name.trim()[0] || 'K').toUpperCase()}
    </div>
  )
}

export function Money({ v, type, size = 16, dec }: { v: number; type: TxType; size?: number; dec?: boolean }) {
  const s = dec ? inr(v, true) : inrAuto(v)
  if (type === 'received') return <span style={{ fontSize: size }} className="tnum font-semibold text-received">+{s}</span>
  if (type === 'transfer') return <span style={{ fontSize: size }} className="tnum inline-flex items-center gap-1 font-semibold text-text-secondary"><Icon name="swap" size={size - 2} />{s}</span>
  return <span style={{ fontSize: size }} className="tnum font-semibold text-ink">−{s}</span>
}

export function TxRow({ t, onClick, last }: { t: Tx; onClick?: () => void; last?: boolean }) {
  const sub = t.type === 'transfer' ? `Transfer · ${t.from} → ${t.to}` : t.refund ? `Refund · linked to ${t.refund}` : `${t.cat ?? 'Needs category'} · ${t.pay}`
  const icon = t.type === 'transfer' ? 'swap' : t.refund ? 'repeat' : t.cat ? CAT_ICON[t.cat] || 'tag' : 'tag'
  const hue = t.type === 'transfer' ? '#7a7f87' : (t.cat && CAT_HUE[t.cat]) || '#7a7f87'
  return (
    <button onClick={onClick} className="lift relative flex min-h-[68px] w-full items-center gap-3 py-3 text-left">
      <span className="flex h-11 w-11 shrink-0 items-center justify-center rounded-[14px]" style={{ background: `color-mix(in oklab, ${hue} 15%, transparent)`, color: hue }}><Icon name={icon} size={20} /></span>
      <span className="min-w-0 flex-1">
        <span className="block truncate text-[16px] font-medium leading-5">{t.title}</span>
        <span className="mt-0.5 flex items-center gap-2 text-[13px] text-text-secondary">
          <span className="truncate">{sub}</span>
          {!t.cat && t.type === 'spent' && <span className="shrink-0 rounded-full bg-surface-2 px-2 py-0.5 text-xs font-medium text-ink">Needs category</span>}
        </span>
      </span>
      <Money v={t.amt} type={t.type} />
      {!last && <span className="hairline-in" />}
    </button>
  )
}

export function Empty({ icon, title, body, action }: { icon: string; title: string; body: string; action?: ReactNode }) {
  return (
    <div className="flex flex-col items-center px-8 py-16 text-center">
      <span className="flex h-14 w-14 items-center justify-center rounded-full bg-surface-2 text-text-secondary"><Icon name={icon} size={24} /></span>
      <div className="mt-4 text-[18px] font-semibold">{title}</div>
      <div className="mt-1 text-[15px] text-text-secondary">{body}</div>
      {action && <div className="mt-5">{action}</div>}
    </div>
  )
}

export const SkeletonRow = () => (
  <div className="a-pulse flex h-[68px] items-center gap-3 px-4">
    <div className="h-11 w-11 rounded-full bg-surface-2" />
    <div className="flex-1 space-y-2"><div className="h-4 w-2/3 rounded-full bg-surface-2" /><div className="h-3 w-1/3 rounded-full bg-surface-2" /></div>
    <div className="h-4 w-14 rounded-full bg-surface-2" />
  </div>
)

export function MonthSwitcher({ title, onPrev, onNext, prevDisabled, nextDisabled }: { title: string; onPrev: () => void; onNext: () => void; prevDisabled?: boolean; nextDisabled?: boolean }) {
  const b = 'flex h-11 w-11 items-center justify-center rounded-full bg-surface disabled:opacity-35'
  return (
    <div className="flex items-center justify-between">
      <button aria-label="Previous month" disabled={prevDisabled} onClick={onPrev} className={b}><Icon name="left" /></button>
      <div className="font-serif text-[34px] leading-none">{title}</div>
      <button aria-label="Next month" disabled={nextDisabled} onClick={onNext} className={b}><Icon name="right" /></button>
    </div>
  )
}

export function DailyBars({ data, selected, onSelect, month, future }: { data: number[]; selected: number; onSelect: (i: number) => void; month: string; future: number }) {
  const max = Math.max(...data, 1)
  const n = data.length
  const sel = Math.min(Math.max(((selected + 0.5) / n) * 100, 14), 86)
  return (
    <div className="relative pt-12">
      <div key={selected} className="a-tip absolute top-0 rounded-[12px] bg-ink px-3 py-1.5 text-[13px] text-on-ink tnum whitespace-nowrap" style={{ left: `${sel}%` }}>
        {selected + 1} {month} · {inrAuto(data[selected])}
      </div>
      <div className="flex h-[132px] items-end gap-[3px]">
        {data.map((v, i) => (
          <button key={i} aria-label={`${i + 1} ${month}`} onClick={() => onSelect(i)} className="flex h-full min-w-0 flex-1 items-end hover:opacity-70">
            <span key={month} className={`a-bar block w-full rounded-full transition-colors duration-200 ${i === selected ? 'bg-ink' : i >= future ? 'bg-surface-2' : 'bg-silver'}`} style={{ height: Math.max((v / max) * 128, 5), animationDelay: `${i * 12}ms` }} />
          </button>
        ))}
      </div>
      <div className="mt-2 flex justify-between text-xs text-text-secondary tnum">
        {[1, 8, 15, 22, n].map((d) => <span key={d}>{d}</span>)}
      </div>
    </div>
  )
}

export function CategoryBar({ name, amount, pct }: { name: string; amount: number; pct: number }) {
  return (
    <div className="py-3">
      <div className="flex items-center justify-between text-[15px]">
        <span className="flex items-center gap-2 font-medium"><Icon name={CAT_ICON[name] || 'tag'} size={18} />{name}</span>
        <span className="tnum"><span className="font-semibold">{inr(amount)}</span> <span className="text-[13px] text-text-secondary">{pct}%</span></span>
      </div>
      <div className="mt-2 h-2 rounded-full bg-surface-2"><div className="h-2 rounded-full bg-ink transition-[width] duration-700" style={{ width: `${pct}%` }} /></div>
    </div>
  )
}

/* ---------- Sheet (glass, swipe to dismiss) ---------- */
export function Sheet({ onClose, children, height = 'auto', z = 40 }: { onClose: () => void; children: ReactNode; height?: string; z?: number }) {
  const [dy, setDy] = useState(0)
  const [closing, setClosing] = useState(false)
  const start = useRef<number | null>(null)
  const close = () => { setClosing(true); setTimeout(onClose, 230) }
  return (
    <div className="absolute inset-0" style={{ zIndex: z }}>
      <div className={`${closing ? 'a-fade-out' : 'a-fade'} absolute inset-0 bg-scrim`} onClick={close} />
      <div className={`${closing ? 'a-sheet-out' : 'a-sheet'} glass absolute inset-x-0 bottom-0 flex flex-col rounded-t-[32px]`} style={{ height, transform: closing ? undefined : `translateY(${dy}px)`, transition: start.current === null ? 'transform .25s' : 'none' }}>
        <div
          className="flex h-8 shrink-0 cursor-grab touch-none items-center justify-center"
          onPointerDown={(e) => { start.current = e.clientY; (e.target as HTMLElement).setPointerCapture(e.pointerId) }}
          onPointerMove={(e) => { if (start.current !== null) setDy(Math.max(0, (e.clientY - start.current) / view.scale)) }}
          onPointerUp={() => { const d = dy; start.current = null; if (d > 110) close(); else setDy(0) }}
        >
          <span className="h-1 w-10 rounded-full bg-silver" />
        </div>
        {children}
      </div>
    </div>
  )
}

/* ---------- Tab bar ---------- */
const TAB_ORDER = ['home', 'activity', 'insights', 'more']
export function TabBar({ active, onTab, onAdd }: { active: string; onTab: (t: string) => void; onAdd: () => void }) {
  const T = ({ id, icon, label }: { id: string; icon: string; label: string }) => {
    const on = active === id
    return (
      <button onClick={() => onTab(id)} aria-label={label} className="relative flex h-[48px] min-w-0 items-center justify-center overflow-hidden rounded-full">
        <span className={`tabbar-bead absolute inset-0 rounded-full transition-all duration-500 ease-[cubic-bezier(.32,.72,0,1)] ${on ? 'scale-100 opacity-100' : 'scale-75 opacity-0'}`} />
        <span className="relative flex items-center gap-1.5">
          <span key={on ? 'on' : 'off'} className={`${on ? 'a-icon' : ''} ${on ? 'text-ink' : 'text-text-secondary'} transition-colors duration-300`}><Icon name={icon} size={22} sw={on ? 1.9 : 1.5} duo={on} /></span>
          <span className={`overflow-hidden whitespace-nowrap text-[13px] font-semibold text-ink transition-all duration-500 ease-[cubic-bezier(.32,.72,0,1)] ${on ? 'max-w-[70px] opacity-100' : 'max-w-0 opacity-0'}`}>{label}</span>
        </span>
      </button>
    )
  }
  const cols = TAB_ORDER.map((t) => (t === active ? '2.3fr' : '1fr')).join(' ')
  return (
    <div className="absolute inset-x-5 bottom-[30px] z-30 flex items-center gap-2.5">
      <div className="tabbar-glass h-[60px] flex-1 rounded-full p-[6px]">
        <div className="grid h-full gap-1 transition-[grid-template-columns] duration-500 ease-[cubic-bezier(.32,.72,0,1)]" style={{ gridTemplateColumns: cols }}>
          <T id="home" icon="home" label="Home" />
          <T id="activity" icon="list" label="Activity" />
          <T id="insights" icon="chart" label="Insights" />
          <T id="more" icon="more" label="More" />
        </div>
      </div>
      <button aria-label="Add transaction" onClick={onAdd} className="fab btn-ink group flex h-[60px] w-[60px] shrink-0 items-center justify-center rounded-full text-on-ink">
        <span className="transition-transform duration-500 ease-[cubic-bezier(.32,.72,0,1)] group-hover:rotate-90 group-active:rotate-180"><Icon name="plus" size={24} sw={2} /></span>
      </button>
    </div>
  )
}

export const Toast = ({ msg }: { msg: string }) => (
  <div key={msg} className="a-pop absolute inset-x-0 bottom-[112px] z-[60] flex justify-center">
    <div className="flex items-center gap-2 rounded-full bg-ink px-5 py-3 text-[15px] font-medium text-on-ink"><Icon name="check" size={16} />{msg}</div>
  </div>
)

export const BackBar = ({ title, onBack, right }: { title: string; onBack: () => void; right?: ReactNode }) => (
  <div className="flex h-12 items-center justify-between">
    <button aria-label="Back" onClick={onBack} className="-ml-2 flex h-11 w-11 items-center justify-center rounded-full"><Icon name="left" size={24} /></button>
    <div className="text-[16px] font-semibold">{title}</div>
    <div className="flex w-11 justify-end">{right}</div>
  </div>
)

/* ---------- Logo: stacked silver layers forming a K ---------- */
export function LogoMark({ size = 72, animate = true }: { size?: number; animate?: boolean }) {
  const d = 'M26 20v40M26 42 52 20M34 41l19 19'
  return (
    <svg width={size} height={size} viewBox="0 0 80 80" fill="none" aria-label="Koshya">
      <defs>
        <linearGradient id="lm-bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stopColor="var(--ink)" stopOpacity=".92" /><stop offset="1" stopColor="var(--ink)" /></linearGradient>
        <linearGradient id="lm-sh" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor="#fff" stopOpacity=".28" /><stop offset=".5" stopColor="#fff" stopOpacity="0" /></linearGradient>
      </defs>
      <rect x="8" y="14" width="64" height="62" rx="20" fill="var(--silver)" opacity=".45" />
      <rect x="4" y="9" width="72" height="62" rx="21" fill="var(--silver)" opacity=".8" />
      <rect x="0" y="3" width="80" height="68" rx="23" fill="url(#lm-bg)" />
      <rect x="0" y="3" width="80" height="68" rx="23" fill="url(#lm-sh)" />
      <path d={d} transform="translate(0 -3)" stroke="var(--on-ink)" strokeWidth="5.5" strokeLinecap="round" strokeLinejoin="round" pathLength={1} className={animate ? 'a-draw-slow' : ''} />
      <circle cx="56" cy="23" r="3.2" fill="var(--on-ink)" className={animate ? 'a-pop' : ''} style={{ animationDelay: '1.1s' }} />
    </svg>
  )
}
