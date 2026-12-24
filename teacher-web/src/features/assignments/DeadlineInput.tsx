// Daalgavriin hugatsaa: "2026.12.31" + tsag. Browser-iin datetime-local ni Mac/Windows-iin
// angli tohirgoond mm/dd/yyyy gej haragddag tul 12/01-iig 1-r sariin 12 gej anduurah ersdeltei.
// Dotood utga hevendee: "YYYY-MM-DDTHH:mm" (hooson = hugatsaagvi).
import { useEffect, useState } from 'react'

const WEEK = ['Ням', 'Даваа', 'Мягмар', 'Лхагва', 'Пүрэв', 'Баасан', 'Бямба']
const HOURS = Array.from({ length: 24 }, (_, h) => h)

function parseDate(s: string): string | null {
  const m = /^\s*(\d{4})[.\-/](\d{1,2})[.\-/](\d{1,2})\s*$/.exec(s)
  if (!m) return null
  const [y, mo, d] = [Number(m[1]), Number(m[2]), Number(m[3])]
  const dt = new Date(y, mo - 1, d)
  if (dt.getFullYear() !== y || dt.getMonth() !== mo - 1 || dt.getDate() !== d) return null
  const p = (n: number) => String(n).padStart(2, '0')
  return `${y}-${p(mo)}-${p(d)}`
}

export function DeadlineInput({ value, onChange }: { value: string; onChange: (v: string) => void }) {
  const [date, setDate] = useState(value ? value.slice(0, 10).replace(/-/g, '.') : '')
  const [hour, setHour] = useState(value ? Number(value.slice(11, 13)) : 18)
  const [bad, setBad] = useState(false)

  useEffect(() => {
    if (!date.trim()) {
      setBad(false)
      onChange('')
      return
    }
    const iso = parseDate(date)
    setBad(!iso)
    if (iso) onChange(`${iso}T${String(hour).padStart(2, '0')}:00`)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [date, hour])

  const iso = parseDate(date)
  const human = iso ? (() => {
    const d = new Date(`${iso}T00:00`)
    return `${WEEK[d.getDay()]}, ${d.getMonth() + 1}-р сарын ${d.getDate()}, ${hour}:00 хүртэл`
  })() : ''

  const quick = (days: number) => {
    const d = new Date()
    d.setDate(d.getDate() + days)
    setDate(`${d.getFullYear()}.${String(d.getMonth() + 1).padStart(2, '0')}.${String(d.getDate()).padStart(2, '0')}`)
  }

  return (
    <div className="deadline">
      <div className="form-row">
        <label className="field field--md">
          <span>Огноо (он.сар.өдөр)</span>
          <input value={date} onChange={(e) => setDate(e.target.value)} placeholder="2026.12.31" inputMode="numeric" maxLength={10} aria-invalid={bad} />
        </label>
        <label className="field field--sm">
          <span>Цаг</span>
          <select value={hour} onChange={(e) => setHour(Number(e.target.value))} disabled={!date.trim()}>
            {HOURS.map((h) => <option key={h} value={h}>{h}:00</option>)}
          </select>
        </label>
        <div className="btn-row align-end">
          <button type="button" className="btn btn--ghost btn--sm" onClick={() => quick(1)}>Маргааш</button>
          <button type="button" className="btn btn--ghost btn--sm" onClick={() => quick(7)}>7 хоногийн дараа</button>
          {date && <button type="button" className="btn btn--ghost btn--sm" onClick={() => setDate('')}>Хугацаагүй</button>}
        </div>
      </div>
      <p className={`small ${bad ? 'notice--error' : 'muted'}`}>
        {bad ? 'Огноог 2026.12.31 хэлбэрээр бичнэ үү.' : date ? human : 'Хоосон бол хугацаагүй.'}
      </p>
    </div>
  )
}
