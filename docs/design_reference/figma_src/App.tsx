import { flushSync } from 'react-dom'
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
  const VT = typeof document !== 'undefined' && 'startViewTransition' in document && !window.matchMedia('(prefers-reduced-motion: reduce)').matches
  const nav = (kind: string, fn: () => void) => {
    if (!VT) return fn()
    document.documentElement.dataset.nav = kind
    ;(document as any).startViewTransition(() => flushSync(fn))
  }
  const push = (r: Route) => nav('forward', () => setStack((s) => [...s, r]))
  const back = () => nav('back', () => setStack((s) => (s.length > 1 ? s.slice(0, -1) : s)))
  const tab = (n: string) => { const ni = order.indexOf(n); nav(ni < 0 || curIdx < 0 ? 'fade' : ni > curIdx ? 'right' : ni < curIdx ? 'left' : 'fade', () => setStack([{ n }])) }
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
        <div key={route.n + (route.id ?? '')} className={`absolute inset-0 ${VT ? '' : ['detail', 'review', 'cats'].includes(route.n) ? 'a-push' : dir}`} style={{ viewTransitionName: 'screen' } as React.CSSProperties}>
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
        <div className="topfade pointer-events-none absolute inset-x-0 top-0 z-20 h-[58px]" />
        {showTabs && <div className="contents"><TabBar active={inTab} onTab={(t) => { tab(t); if (t === 'activity') goActivity() }} onAdd={() => openAdd('spent')} /></div>}

        {sheet && <AddSheet key={sheet.k} catState={catState} saved={saved} initialMode={sheet.mode} edit={sheet.edit} onClose={() => setSheet(null)} onSave={onSave} />}
        {del && detail && <DeleteSheet onCancel={() => setDel(false)} onConfirm={() => { setTxs((a) => a.filter((x) => x.id !== detail.id)); setDel(false); back(); say('Deleted') }} />}
        {picker && detail && <CategoryPicker cats={[...new Set([...saved, ...ALL_SPENT])]} selected={detail.cat} onClose={() => setPicker(false)} onPick={(c) => { setTxs((a) => a.map((x) => (x.id === detail.id ? { ...x, cat: c } : x))); setPicker(false); say('Saved') }} />}
        {toast && <Toast msg={toast} />}
      </div>
      </div>
    </div>
  )
}
