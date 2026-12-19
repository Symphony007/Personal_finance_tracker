# Koshya full frontend code

## `src/index.css`

```css
@import url('https://fonts.googleapis.com/css2?family=Geist:wght@400;500;600&family=Instrument+Serif&display=swap');
@import 'tailwindcss';

@custom-variant dark (&:where(.dark, .dark *));
:root {
  --canvas: #f5f5f7; --surface: #ffffff; --surface-2: #e8e8ed; --silver: #d2d2d7;
  --text-secondary: #6e6e73; --ink: #1d1d1f; --on-ink: #ffffff;
  --hairline: rgba(0,0,0,.08); --received: #1d8348; --destructive: #d70015;
  --scrim: rgba(0,0,0,.35); --page: #e4e4e8;
  --glass-bg: linear-gradient(180deg, rgba(255,255,255,.78), rgba(255,255,255,.5));
  --glass-border: rgba(255,255,255,.7);
  --glass-shadow: 0 12px 36px rgba(0,0,0,.14), inset 0 1px 0 rgba(255,255,255,.9);
  --bead-bg: rgba(120,120,128,.16);
  --card-shadow: 0 0 0 .5px rgba(0,0,0,.06), 0 1px 2px rgba(0,0,0,.03), 0 12px 32px -12px rgba(30,40,70,.12);
  --thumb: #ffffff;
  --hero-bg: linear-gradient(150deg, #34373e 0%, #15161a 55%, #0a0a0c 100%);
  --amb1: rgba(150,170,210,.5); --amb2: rgba(225,205,180,.45); --amb3: rgba(170,185,215,.4);
}
.dark {
  --canvas: #000000; --surface: #1c1c1e; --surface-2: #2c2c2e; --silver: #48484a;
  --text-secondary: #98989f; --ink: #f5f5f7; --on-ink: #000000;
  --hairline: rgba(255,255,255,.1); --received: #30d158; --destructive: #ff6961;
  --scrim: rgba(0,0,0,.6); --page: #111113;
  --glass-bg: linear-gradient(180deg, rgba(60,60,64,.7), rgba(30,30,32,.5));
  --glass-border: rgba(255,255,255,.14);
  --glass-shadow: 0 12px 36px rgba(0,0,0,.6), inset 0 1px 0 rgba(255,255,255,.14);
  --bead-bg: rgba(255,255,255,.14);
  --card-shadow: 0 0 0 .5px rgba(255,255,255,.07);
  --thumb: #636366;
  --hero-bg: linear-gradient(150deg, #4a4e58 0%, #25272d 55%, #17181c 100%);
  --amb1: rgba(70,90,160,.35); --amb2: rgba(40,110,120,.22); --amb3: rgba(90,70,150,.28);
  color-scheme: dark;
}
@theme inline {
  --color-canvas: var(--canvas);
  --color-surface: var(--surface);
  --color-surface-2: var(--surface-2);
  --color-silver: var(--silver);
  --color-text-secondary: var(--text-secondary);
  --color-ink: var(--ink);
  --color-on-ink: var(--on-ink);
  --color-hairline: var(--hairline);
  --color-received: var(--received);
  --color-destructive: var(--destructive);
  --color-scrim: var(--scrim);
  --font-sans: 'Geist', 'Inter', system-ui, sans-serif;
  --font-serif: 'Instrument Serif', serif;
}

@layer base {
  html,
  body {
    background: var(--page);
    transition: background-color .5s ease;
    -webkit-font-smoothing: antialiased;
    -moz-osx-font-smoothing: grayscale;
  }
  body {
    font-family: var(--font-sans);
    color: var(--color-ink);
    font-size: 15px;
  }
  button {
    cursor: pointer;
    -webkit-tap-highlight-color: transparent;
  }
  input::placeholder {
    color: var(--color-text-secondary);
  }
}

@layer utilities {
  .tnum {
    font-variant-numeric: tabular-nums;
  }
  .glass {
    background: var(--glass-bg);
    backdrop-filter: blur(28px) saturate(1.8);
    -webkit-backdrop-filter: blur(28px) saturate(1.8);
    border: 1px solid var(--glass-border);
    box-shadow: var(--glass-shadow);
  }
  .noscroll {
    scrollbar-width: none;
  }
  .noscroll::-webkit-scrollbar {
    display: none;
  }
}

@keyframes fadeIn { from { opacity: 0 } to { opacity: 1 } }
@keyframes riseIn { from { opacity: 0; transform: translateY(8px) } to { opacity: 1; transform: none } }
@keyframes sheetIn { from { transform: translateY(100%) } to { transform: none } }
@keyframes pulse2 { 0%,100% { opacity: 1 } 50% { opacity: .5 } }
.a-fade { animation: fadeIn 0.9s ease both }
.a-rise { animation: riseIn 0.9s ease both }
.a-sheet { animation: sheetIn 0.32s cubic-bezier(.2,.8,.2,1) both }
.a-pulse { animation: pulse2 1.4s ease-in-out infinite }

@keyframes screenIn { from { opacity: 0; transform: translateY(10px) } to { opacity: 1; transform: none } }
@keyframes pushIn { from { opacity: 0; transform: translateX(28px) } to { opacity: 1; transform: none } }
@keyframes sheetOut { to { transform: translateY(100%) } }
@keyframes fadeOut { to { opacity: 0 } }
@keyframes barGrow { from { transform: scaleY(0) } to { transform: scaleY(1) } }
@keyframes pop { 0% { transform: scale(.7); opacity: 0 } 60% { transform: scale(1.06) } 100% { transform: none; opacity: 1 } }
@keyframes tip { from { opacity: 0; transform: translate(-50%, 4px) } to { opacity: 1; transform: translate(-50%, 0) } }
.a-screen { animation: screenIn .38s cubic-bezier(.2,.8,.2,1) both }
.a-push { animation: pushIn .38s cubic-bezier(.2,.8,.2,1) both }
.a-sheet-out { animation: sheetOut .24s ease-in both }
.a-fade-out { animation: fadeOut .24s ease-in both }
.a-bar { transform-origin: bottom; animation: barGrow .55s cubic-bezier(.2,.8,.2,1) both }
.a-pop { animation: pop .35s cubic-bezier(.2,.8,.2,1) both }
.a-tip { animation: tip .2s ease both }
.stagger > * { animation: riseIn .5s cubic-bezier(.2,.8,.2,1) both }
.stagger > *:nth-child(1) { animation-delay: .02s }
.stagger > *:nth-child(2) { animation-delay: .07s }
.stagger > *:nth-child(3) { animation-delay: .12s }
.stagger > *:nth-child(4) { animation-delay: .17s }
.stagger > *:nth-child(5) { animation-delay: .22s }
.stagger > *:nth-child(6) { animation-delay: .27s }
.stagger > *:nth-child(n+7) { animation-delay: .32s }
@layer utilities {
  .press { transition: transform .15s ease, background-color .2s ease, opacity .2s ease, color .2s ease; }
  .press:active { transform: scale(.96); }
  @media (hover: hover) {
    .lift:hover { background-color: rgba(11,11,12,.04); }
    .press:hover:not(:disabled) { opacity: .88; }
  }
}
button { transition: transform .15s ease, background-color .2s ease, opacity .2s ease, color .2s ease; }
button:active:not(:disabled) { transform: scale(.97); }
@media (prefers-reduced-motion: reduce) { *, *::before, *::after { animation-duration: .01ms !important; transition-duration: .01ms !important; } }
@keyframes fromRight { from { opacity: 0; transform: translateX(36px) } to { opacity: 1; transform: none } }
@keyframes fromLeft { from { opacity: 0; transform: translateX(-36px) } to { opacity: 1; transform: none } }
.a-from-right { animation: fromRight .45s cubic-bezier(.2,.8,.2,1) both }
.a-from-left { animation: fromLeft .45s cubic-bezier(.2,.8,.2,1) both }

/* Apple-style spring easing and smooth theme crossfade */
.a-sheet { animation-duration: .5s; animation-timing-function: cubic-bezier(.32,.72,0,1) }
.a-screen, .a-push, .a-from-right, .a-from-left { animation-timing-function: cubic-bezier(.32,.72,0,1); animation-duration: .5s }

.ambient { background:
  radial-gradient(60% 38% at 100% 0%, var(--amb1), transparent 72%),
  radial-gradient(55% 34% at 0% 34%, var(--amb2), transparent 72%),
  radial-gradient(70% 40% at 90% 100%, var(--amb3), transparent 72%); }
.tabbar-glass { background: var(--glass-bg); backdrop-filter: blur(30px) saturate(2); -webkit-backdrop-filter: blur(30px) saturate(2);
  border: .5px solid var(--glass-border);
  box-shadow: 0 18px 40px -12px rgba(20,25,45,.28), 0 2px 6px rgba(0,0,0,.06), inset 0 1px 0 rgba(255,255,255,.55), inset 0 -1px 0 rgba(255,255,255,.12), inset 0 0 18px rgba(255,255,255,.08); }
.dark .tabbar-glass { box-shadow: 0 18px 40px -12px rgba(0,0,0,.8), inset 0 1px 0 rgba(255,255,255,.2), inset 0 -1px 0 rgba(255,255,255,.04); }
.tabbar-bead { background: var(--bead-bg); box-shadow: inset 0 0 0 .5px rgba(255,255,255,.35), inset 0 1px 0 rgba(255,255,255,.3), 0 2px 8px rgba(0,0,0,.06); }
.btn-ink { background: linear-gradient(180deg, color-mix(in oklab, var(--ink) 86%, white), var(--ink)); box-shadow: inset 0 1px 0 rgba(255,255,255,.22), 0 8px 18px -8px rgba(0,0,0,.45); }
.hero { background: var(--hero-bg); box-shadow: 0 24px 48px -20px rgba(10,12,24,.55), inset 0 1px 0 rgba(255,255,255,.18), inset 0 0 0 .5px rgba(255,255,255,.08); }
.hero { --mx: 85%; --my: -5%; }
.hero::before { transition: opacity .4s; content:''; position:absolute; inset:0; background: radial-gradient(60% 55% at var(--mx, 85%) var(--my, -5%), rgba(255,255,255,.16), transparent 65%); pointer-events:none; }
@keyframes draw { from { stroke-dashoffset: 1 } to { stroke-dashoffset: 0 } }
.a-draw { stroke-dasharray: 1; stroke-dashoffset: 0; animation: draw 1.4s cubic-bezier(.32,.72,0,1) both }
.hairline-in { position:absolute; bottom:0; left:58px; right:0; height:.5px; background: var(--hairline); }

@keyframes iconPop { 0% { transform: scale(.7) translateY(3px) } 55% { transform: scale(1.18) translateY(-2px) } 100% { transform: none } }
.a-icon { animation: iconPop .55s cubic-bezier(.34,1.56,.64,1) both }
@keyframes ping { 0% { transform: scale(.6); opacity: .5 } 100% { transform: scale(2.2); opacity: 0 } }
.a-ping { transform-box: fill-box; transform-origin: center; animation: ping 2.2s ease-out 1.2s infinite }
.fab { transition: transform .5s cubic-bezier(.32,.72,0,1), box-shadow .3s ease; }
.fab:hover { transform: translateY(-2px) scale(1.04); }
.fab:active { transform: scale(.9) !important; }
.lift { transition: background-color .25s ease, transform .3s cubic-bezier(.32,.72,0,1); }
.lift:active { transform: scale(.985); background-color: rgba(120,120,128,.1); }
.stagger > * { animation-name: riseIn; animation-duration: .7s; animation-timing-function: cubic-bezier(.32,.72,0,1) }
@keyframes riseIn { from { opacity: 0; transform: translateY(16px) scale(.985); filter: blur(4px) } to { opacity: 1; transform: none; filter: blur(0) } }
@keyframes float { 0%,100% { transform: translate3d(0,0,0) } 50% { transform: translate3d(0,-14px,0) } }
.ambient { animation: float 14s ease-in-out infinite; }
```

## `src/ui.tsx`

```tsx
import { useEffect, useRef, useState, type ReactNode } from 'react'

/* ---------- Icons (rounded 1.75 line set) ---------- */
const c = (x: number, y: number, r: number) =>
  `M${x} ${y}m-${r} 0a${r} ${r} 0 1 0 ${r * 2} 0a${r} ${r} 0 1 0 -${r * 2} 0`
const P: Record<string, string> = {
  plus: 'M5 12h14M12 5v14',
  home: 'M3 10.5 12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z',
  list: 'M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01',
  chart: 'M3 3v18h18M8 17v-5M13 17V7M18 17v-8',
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
export function Icon({ name, size = 20, className = '', sw = 1.75 }: { name: string; size?: number; className?: string; sw?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={sw} strokeLinecap="round" strokeLinejoin="round" className={className} aria-hidden>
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
          <span key={on ? 'on' : 'off'} className={`${on ? 'a-icon' : ''} ${on ? 'text-ink' : 'text-text-secondary'} transition-colors duration-300`}><Icon name={icon} size={22} sw={on ? 2 : 1.6} /></span>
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
```

## `src/sheets.tsx`

```tsx
import { useState } from 'react'
import { ACCOUNTS, ALL_SPENT, Button, CAT_ICON, Chip, Icon, RECEIVED_CATS, Segmented, Sheet, TextInput, suggest, type Tx, type TxType } from './ui'

export function CategoryPicker({ cats, selected, onPick, onClose }: { cats: string[]; selected: string | null; onPick: (c: string) => void; onClose: () => void }) {
  const [q, setQ] = useState('')
  const list = cats.filter((c) => c.toLowerCase().includes(q.toLowerCase()))
  return (
    <Sheet onClose={onClose} height="70%" z={50}>
      <div className="px-5 pb-[34px] flex min-h-0 flex-1 flex-col">
        <div className="text-[20px] font-semibold">All categories</div>
        <TextInput value={q} onChange={setQ} placeholder="Search categories" icon="search" className="mt-3" />
        <div className="noscroll mt-2 min-h-0 flex-1 overflow-y-auto">
          {list.map((c) => (
            <button key={c} onClick={() => onPick(c)} className="flex h-14 w-full items-center gap-3 border-b border-hairline text-left">
              <span className="flex h-10 w-10 items-center justify-center rounded-full bg-silver/60"><Icon name={CAT_ICON[c] || 'tag'} size={18} /></span>
              <span className="flex-1 text-[16px]">{c}</span>
              {selected === c && <Icon name="check" />}
            </button>
          ))}
          {!list.length && <div className="py-10 text-center text-[15px] text-text-secondary">{cats.length ? 'No match. Try another name.' : 'No categories yet. They appear as you add expenses.'}</div>}
        </div>
      </div>
    </Sheet>
  )
}

const KEYS = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0', 'del']
const fmtAmt = (s: string) => {
  const [i, d] = s.split('.')
  return (Number(i || 0)).toLocaleString('en-IN') + (d !== undefined ? '.' + d : '')
}

export function AddSheet({ catState, saved, initialMode, edit, onClose, onSave }: { catState: 'A' | 'B' | 'C'; saved: string[]; initialMode: TxType; edit?: Tx | null; onClose: () => void; onSave: (t: Omit<Tx, 'id'> & { id?: number }) => void }) {
  const [mode, setMode] = useState<TxType>(edit?.type ?? initialMode)
  const [amt, setAmt] = useState(edit ? String(edit.amt) : '')
  const [pay, setPay] = useState<'Cash' | 'UPI'>(edit?.pay ?? 'UPI')
  const [day, setDay] = useState(edit?.day ?? 'Today')
  const [desc, setDesc] = useState(edit?.title ?? (catState === 'C' ? 'Paid someone' : ''))
  const [cat, setCat] = useState<string | null | undefined>(edit?.cat ?? undefined) // undefined = follow suggestion
  const [picker, setPicker] = useState(false)
  const [adding, setAdding] = useState(false)
  const [newName, setNewName] = useState('')
  const [extra, setExtra] = useState<string[]>([])
  const [from, setFrom] = useState(ACCOUNTS[0])
  const [to, setTo] = useState(ACCOUNTS[1])

  const pool = mode === 'received' ? RECEIVED_CATS : [...saved, ...extra.filter((e) => !saved.includes(e))]
  const sug = mode === 'spent' ? suggest(desc) : null
  const chosen = cat === undefined ? sug : cat
  const needs = mode === 'spent' && desc.trim().length > 0 && !chosen
  const chips = pool.filter((c) => c !== sug)
  const dayOpts = ['Today', 'Yesterday', '12 Nov']

  const press = (k: string) => {
    if (k === 'del') return setAmt((a) => a.slice(0, -1))
    if (k === '.') return setAmt((a) => (a.includes('.') ? a : (a || '0') + '.'))
    setAmt((a) => (a.includes('.') && a.split('.')[1].length >= 2) || a.replace('.', '').length >= 9 ? a : a === '0' ? k : a + k)
  }
  const cycle = (cur: string, other: string, set: (s: string) => void) => {
    const opts = ACCOUNTS.filter((a) => a !== other)
    set(opts[(opts.indexOf(cur) + 1) % opts.length])
  }
  const num = Number(amt || 0)
  const save = () =>
    onSave({
      id: edit?.id, type: mode, amt: num, pay, day,
      title: desc.trim() || (mode === 'transfer' ? 'Transfer' : mode === 'received' ? 'Money received' : 'Expense'),
      cat: mode === 'transfer' ? null : chosen ?? null,
      from: mode === 'transfer' ? from : undefined, to: mode === 'transfer' ? to : undefined,
    })
  const addNew = () => {
    const n = newName.trim()
    if (n) { setExtra((e) => [...e, n]); setCat(n) }
    setAdding(false); setNewName('')
  }
  const amtColor = mode === 'received' ? 'text-received' : 'text-ink'

  return (
    <>
      <Sheet onClose={onClose} height="88%">
        <div className="noscroll min-h-0 flex-1 overflow-y-auto px-5">
          <div className="flex items-center justify-between pb-3">
            <div className="text-[20px] font-semibold">{edit ? 'Edit transaction' : 'Add transaction'}</div>
            <button aria-label="Close" onClick={onClose} className="flex h-11 w-11 items-center justify-center rounded-full bg-surface-2"><Icon name="x" /></button>
          </div>
          <Segmented<TxType> value={mode} onChange={setMode} options={[{ id: 'spent', label: 'Spent' }, { id: 'received', label: 'Received' }, { id: 'transfer', label: 'Transfer' }]} />

          <div className={`tnum flex h-[72px] items-center justify-center text-[48px] font-semibold tracking-tight ${num ? amtColor : 'text-silver'}`}>
            <span className="mr-1">{mode === 'received' ? '+' : mode === 'spent' ? '−' : ''}₹</span>{amt ? fmtAmt(amt) : '0'}
          </div>

          <div className="grid grid-cols-3 gap-x-3 gap-y-1">
            {KEYS.map((k) => (
              <button key={k} aria-label={k === 'del' ? 'Delete digit' : k} onClick={() => press(k)} className="flex h-12 items-center justify-center rounded-[16px] text-[24px] font-medium active:bg-surface-2">
                {k === 'del' ? <Icon name="backspace" size={24} /> : k}
              </button>
            ))}
          </div>

          <div className="noscroll mt-3 flex gap-2">
            <Chip icon="calendar" onClick={() => setDay(dayOpts[(dayOpts.indexOf(day) + 1) % 3])}>{day}</Chip>
            <Chip selected={pay === 'Cash'} onClick={() => setPay('Cash')}>Cash</Chip>
            <Chip selected={pay === 'UPI'} onClick={() => setPay('UPI')}>UPI</Chip>
          </div>

          {mode === 'transfer' ? (
            <div className="mt-3">
              <div className="overflow-hidden rounded-[16px] bg-surface-2">
                {[['From', from, () => cycle(from, to, setFrom)], ['To', to, () => cycle(to, from, setTo)]].map(([l, v, f], i) => (
                  <button key={l as string} onClick={f as () => void} className={`flex h-14 w-full items-center justify-between px-4 ${i ? 'border-t border-hairline' : ''}`}>
                    <span className="text-[15px] text-text-secondary">{l as string}</span>
                    <span className="flex items-center gap-1 text-[16px] font-medium">{v as string}<Icon name="down" size={18} /></span>
                  </button>
                ))}
              </div>
              <p className="mt-3 text-[13px] text-text-secondary">Transfers between your own accounts are not counted as spending or income.</p>
            </div>
          ) : (
            <>
              <TextInput value={desc} onChange={(v) => { setDesc(v); setCat(undefined) }} placeholder="What was this for?" className="mt-3" />
              <div className="mt-4 text-xs font-medium tracking-wider text-text-secondary">CATEGORY</div>
              {adding ? (
                <div className="mt-2 flex gap-2">
                  <TextInput autoFocus value={newName} onChange={setNewName} placeholder="New category name" className="flex-1" />
                  <Button onClick={addNew} className="h-[52px] px-5">Add</Button>
                </div>
              ) : (
                <div className="noscroll -mx-5 mt-2 flex gap-2 overflow-x-auto px-5">
                  {needs && <Chip muted>Needs category</Chip>}
                  {sug && <Chip suggested selected={chosen === sug} onClick={() => setCat(sug)}>Suggested: {sug}</Chip>}
                  {chips.map((c) => <Chip key={c} selected={chosen === c} onClick={() => setCat(c)}>{c}</Chip>)}
                  <Chip onClick={() => setPicker(true)}>All categories</Chip>
                  <Chip icon="plus" onClick={() => setAdding(true)}>New</Chip>
                </div>
              )}
              {!pool.length && !sug && !needs && !adding && <p className="mt-2 text-[13px] text-text-secondary">Categories appear as you add expenses</p>}
              {needs && <p className="mt-2 text-[13px] text-text-secondary">You can categorise this later</p>}
            </>
          )}
          <div className="h-4" />
        </div>
        <div className="shrink-0 px-5 pb-[34px] pt-2">
          <Button className="w-full" disabled={num <= 0 || (mode === 'transfer' && from === to)} onClick={save}>Save</Button>
        </div>
      </Sheet>
      {picker && <CategoryPicker cats={mode === 'received' ? RECEIVED_CATS : pool.length ? pool : []} selected={chosen ?? null} onPick={(c) => { setCat(c); setPicker(false) }} onClose={() => setPicker(false)} />}
    </>
  )
}

export function DeleteSheet({ onCancel, onConfirm }: { onCancel: () => void; onConfirm: () => void }) {
  return (
    <Sheet onClose={onCancel}>
      <div className="px-5 pb-[34px]">
        <div className="text-[20px] font-semibold">Delete this transaction?</div>
        <p className="mt-1 text-[15px] text-text-secondary">It will be removed from your records and totals. This cannot be undone.</p>
        <div className="mt-6 space-y-2">
          <Button variant="destructive" className="w-full" icon="trash" onClick={onConfirm}>Delete</Button>
          <Button variant="ghost" className="w-full" onClick={onCancel}>Cancel</Button>
        </div>
      </div>
    </Sheet>
  )
}

export { ALL_SPENT }
```

## `src/screens.tsx`

```tsx
import { useEffect, useRef, useState } from 'react'
import { CountUp, Avatar, BackBar, Button, CAT_ICON, Card, CategoryBar, Chip, DailyBars, Empty, Icon, MonthSwitcher, Money, Segmented, SkeletonRow, Toggle, TextInput, TxRow, inr, inrAuto, type Tx, type TxType } from './ui'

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
      <div className="a-fade font-serif text-[64px] leading-none">Koshya</div>
      <div className="a-fade mt-5 h-px w-12 bg-silver" style={{ animationDelay: '0.7s' }} />
      <div className="a-fade mt-5 text-[15px] text-text-secondary" style={{ animationDelay: '1.1s' }}>Your money, quietly in order.</div>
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
function Spark({ data }: { data: number[] }) {
  let acc = 0
  const cum = data.map((v) => (acc += v))
  const last = data.reduce((l, v, i) => (v ? i : l), 0)
  const pts = cum.slice(0, last + 1)
  const max = Math.max(...cum, 1)
  const W = 313, H = 56
  const xy = (v: number, i: number) => `${(i / (data.length - 1)) * W},${H - 4 - (v / max) * (H - 10)}`
  const line = pts.map((v, i) => (i ? 'L' : 'M') + xy(v, i)).join(' ')
  const [ex, ey] = xy(pts[pts.length - 1], pts.length - 1).split(',')
  return (
    <svg viewBox={`0 0 ${W} ${H}`} className="relative mt-3 block w-full overflow-visible text-ink" height={H}>
      <defs><linearGradient id="sg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor="currentColor" stopOpacity=".14" /><stop offset="1" stopColor="currentColor" stopOpacity="0" /></linearGradient></defs>
      <path d={`${line} L${ex},${H} L0,${H} Z`} fill="url(#sg)" className="a-fade" />
      <path d={line} pathLength={1} fill="none" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round" className="a-draw" />
      <circle cx={ex} cy={ey} r="4" fill="currentColor" className="a-pop" style={{ animationDelay: '1s' }} /><circle cx={ex} cy={ey} r="9" fill="currentColor" opacity=".18" className="a-ping" />
    </svg>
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
        <Spark key={'s' + mi} data={monthData(mi, 'spent')} />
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
    <button onClick={onClick} className={`flex min-h-14 w-full items-center gap-3 px-4 text-left ${last ? '' : 'border-b border-hairline'}`}>
      <Icon name={icon} size={20} className="text-text-secondary" /><span className="flex-1 text-[16px]">{label}</span>{right ?? <Icon name="right" size={18} className="text-text-secondary" />}
    </button>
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
```

## `src/App.tsx`

```tsx
import { useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react'
import { Activity, Categories, Detail, Home, Insights, More, Onboarding, Profile, Review, Splash, MONTHS, type Detected } from './screens'
import { AddSheet, CategoryPicker, DeleteSheet } from './sheets'
import { ALL_SPENT, DEFAULT_SAVED, INITIAL_TX, TabBar, Toast, view, type Tx, type TxType } from './ui'

type Route = { n: string; id?: number }
const TABS = ['home', 'activity', 'insights', 'more']
const DETECTED: Detected[] = [
  { id: 1, title: 'Swiggy Instamart', amt: 349, src: 'Detected from a bank message · Today', pick: 'Groceries' },
  { id: 2, title: 'Paid to Ravi K', amt: 1200, src: 'Detected from a UPI alert · Yesterday', pick: 'Food & Dining' },
]

export default function App() {
  const [stack, setStack] = useState<Route[]>([{ n: 'splash' }])
  const [name, setName] = useState('Aarav')
  const [txs, setTxs] = useState<Tx[]>(INITIAL_TX)
  const [saved, setSaved] = useState<string[]>(DEFAULT_SAVED)
  const [catState, setCatState] = useState<'A' | 'B' | 'C'>('B')
  const [mi, setMi] = useState(1)
  const [sheet, setSheet] = useState<{ mode: TxType; edit?: Tx | null; k: number } | null>(null)
  const [del, setDel] = useState(false)
  const [picker, setPicker] = useState(false)
  const [toast, setToast] = useState<string | null>(null)
  const [detected, setDetected] = useState(DETECTED)
  const [loading, setLoading] = useState(false)

  const [dark, setDark] = useState(() => localStorage.getItem('koshya-theme') ? localStorage.getItem('koshya-theme') === 'dark' : window.matchMedia('(prefers-color-scheme: dark)').matches)
  useLayoutEffect(() => { document.documentElement.classList.toggle('dark', dark); localStorage.setItem('koshya-theme', dark ? 'dark' : 'light') }, [dark])

  const [scale, setScale] = useState(1)
  useLayoutEffect(() => {
    const f = () => { const sc = Math.min(window.innerWidth / 393, window.innerHeight / 852); view.scale = sc; setScale(sc) }
    f(); window.addEventListener('resize', f); return () => window.removeEventListener('resize', f)
  }, [])
  const route = stack[stack.length - 1]
  const order = ['home', 'activity', 'insights', 'more']
  const prevIdx = useRef(0)
  const curIdx = order.indexOf(route.n)
  const dir = curIdx < 0 ? 'a-screen' : curIdx >= prevIdx.current ? 'a-from-right' : 'a-from-left'
  useEffect(() => { if (curIdx >= 0) prevIdx.current = curIdx }, [curIdx])
  const push = (r: Route) => setStack((s) => [...s, r])
  const back = () => setStack((s) => (s.length > 1 ? s.slice(0, -1) : s))
  const tab = (n: string) => setStack([{ n }])
  const say = useCallback((m: string) => setToast(m), [])
  useEffect(() => { if (!toast) return; const t = setTimeout(() => setToast(null), 1800); return () => clearTimeout(t) }, [toast])
  const goActivity = useCallback(() => { setLoading(true); setTimeout(() => setLoading(false), 700) }, [])

  const detail = txs.find((t) => t.id === route.id)
  const openAdd = (mode: TxType, edit?: Tx | null) => setSheet({ mode, edit, k: Date.now() })
  const setState = (s: 'A' | 'B' | 'C') => { setCatState(s); setSaved(s === 'A' ? [] : DEFAULT_SAVED); setSheet({ mode: 'spent', k: Date.now() }) }

  const onSave = (t: Omit<Tx, 'id'> & { id?: number }) => {
    if (t.cat && t.type === 'spent') setSaved((s) => (s.includes(t.cat!) ? s : [...s, t.cat!]))
    if (t.id) setTxs((a) => a.map((x) => (x.id === t.id ? { ...x, ...t, id: x.id } : x)))
    else setTxs((a) => [{ ...t, id: Date.now() }, ...a])
    setSheet(null)
    say('Saved')
  }

  const inTab = route.n === 'detail' ? 'activity' : route.n === 'review' ? 'home' : route.n === 'cats' ? 'more' : route.n
  const showTabs = TABS.includes(inTab) && !['splash', 'onboard', 'profile'].includes(route.n)

  return (
    <div className="fixed inset-0 flex items-center justify-center overflow-hidden">
      <aside className="absolute left-8 top-8 z-10 hidden w-52 text-[13px] text-text-secondary xl:block">
        <div className="mb-2 font-medium text-ink">Prototype states</div>
        <div className="mb-1">Add transaction</div>
        <div className="mb-4 flex gap-1.5">
          {(['A', 'B', 'C'] as const).map((s) => <button key={s} onClick={() => setState(s)} className={`h-9 flex-1 rounded-full text-[13px] font-medium ${catState === s ? 'bg-ink text-white' : 'bg-surface'}`}>{s}</button>)}
        </div>
        <div className="mb-4 leading-5">A: first expense, no categories. B: normal. C: vague description.</div>
        <button onClick={() => { tab('activity'); goActivity() }} className="mb-2 h-9 w-full rounded-full bg-surface font-medium">Activity loading</button>
        <button onClick={() => setDark(!dark)} className="mb-2 h-9 w-full rounded-full bg-surface font-medium">{dark ? 'Light mode' : 'Dark mode'}</button>
        <button onClick={() => { setDetected(DETECTED); setStack([{ n: 'splash' }]) }} className="h-9 w-full rounded-full bg-surface font-medium">Restart prototype</button>
      </aside>

      <div style={{ width: 393 * scale, height: 852 * scale }} className="shrink-0">
      <div style={{ transform: `scale(${scale})`, transformOrigin: 'top left' }} className="relative h-[852px] w-[393px] overflow-hidden bg-canvas"><div className="ambient pointer-events-none absolute inset-0" />
        <div key={route.n + (route.id ?? '')} className={`absolute inset-0 ${['detail', 'review', 'cats'].includes(route.n) ? 'a-push' : dir}`}>
        {route.n === 'splash' && <Splash onDone={() => tab('onboard')} />}
        {route.n === 'onboard' && <Onboarding onDone={() => tab('profile')} />}
        {route.n === 'profile' && <Profile name={name} setName={setName} onDone={() => tab('home')} />}
        {route.n === 'home' && <Home name={name} txs={txs} mi={mi} setMi={setMi} review={detected.length} onAdd={(m) => openAdd(m)} onOpen={() => push({ n: 'review' })} onTx={(id) => push({ n: 'detail', id })} onViewAll={() => tab('activity')} />}
        {route.n === 'activity' && <Activity txs={txs} loading={loading} onAdd={() => openAdd('spent')} onTx={(id) => push({ n: 'detail', id })} />}
        {route.n === 'insights' && <Insights mi={mi} setMi={setMi} />}
        {route.n === 'more' && <More name={name} onNav={(n) => push({ n })} toast={say} onReplay={() => setStack([{ n: 'onboard' }])} dark={dark} setDark={setDark} />}
        {route.n === 'review' && <Review items={detected} onBack={back}
          onDismiss={(id) => setDetected((d) => d.filter((x) => x.id !== id))}
          onConfirm={(d, cat) => { setTxs((a) => [{ id: Date.now(), title: d.title, amt: d.amt, type: 'spent', cat, pay: 'UPI', day: 'Today' }, ...a]); setDetected((x) => x.filter((y) => y.id !== d.id)); say('Saved') }} />}
        {route.n === 'cats' && <Categories saved={saved} onBack={back} />}
        {route.n === 'detail' && detail && <Detail t={detail} onBack={back} onEdit={() => openAdd(detail.type, detail)} onDelete={() => setDel(true)} onCat={() => setPicker(true)} />}

        </div>
        {showTabs && <TabBar active={inTab} onTab={(t) => { tab(t); if (t === 'activity') goActivity() }} onAdd={() => openAdd('spent')} />}

        {sheet && <AddSheet key={sheet.k} catState={catState} saved={saved} initialMode={sheet.mode} edit={sheet.edit} onClose={() => setSheet(null)} onSave={onSave} />}
        {del && detail && <DeleteSheet onCancel={() => setDel(false)} onConfirm={() => { setTxs((a) => a.filter((x) => x.id !== detail.id)); setDel(false); back(); say('Deleted') }} />}
        {picker && detail && <CategoryPicker cats={[...new Set([...saved, ...ALL_SPENT])]} selected={detail.cat} onClose={() => setPicker(false)} onPick={(c) => { setTxs((a) => a.map((x) => (x.id === detail.id ? { ...x, cat: c } : x))); setPicker(false); say('Saved') }} />}
        {toast && <Toast msg={toast} />}
      </div>
      </div>
    </div>
  )
}
```
