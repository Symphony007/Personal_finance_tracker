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
