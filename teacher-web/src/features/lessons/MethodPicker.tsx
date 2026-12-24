// Arga zvi songoh: zoriltod tohiroh 5 arga sanal bolgono, bagsh olon argyg songono, uuriinhuu argyg nemne.
import { useState } from 'react'

interface Props {
  value: string[]
  suggested: string[]
  all: string[]
  onChange: (v: string[]) => void
  compact?: boolean
}

export function MethodPicker({ value, suggested, all, onChange, compact }: Props) {
  const [custom, setCustom] = useState('')
  const [more, setMore] = useState(false)
  const toggle = (m: string) => onChange(value.includes(m) ? value.filter((x) => x !== m) : [...value, m].slice(0, 8))
  // sanal bolgoson + songoson (uuriin nemsen ch) chip bolj haragdana
  const shown = [...new Set([...suggested, ...value])]
  const rest = all.filter((m) => !shown.includes(m))
  const add = () => {
    const v = custom.trim().slice(0, 60)
    if (v && !value.includes(v)) onChange([...value, v].slice(0, 8))
    setCustom('')
  }
  return (
    <div className={`mpick${compact ? ' mpick--compact' : ''}`}>
      <div className="chips" role="group" aria-label="Арга зүй">
        {shown.map((m) => (
          <button key={m} type="button" className={`chip${value.includes(m) ? ' is-active' : ''}`} aria-pressed={value.includes(m)} onClick={() => toggle(m)}>
            {value.includes(m) && <span aria-hidden="true">✓ </span>}
            {m}
            {suggested.includes(m) && !value.includes(m) && <span className="mpick__hint"> · санал</span>}
          </button>
        ))}
        {more && rest.map((m) => (
          <button key={m} type="button" className="chip" aria-pressed={false} onClick={() => toggle(m)}>{m}</button>
        ))}
        {rest.length > 0 && (
          <button type="button" className="chip chip--ghost" onClick={() => setMore((x) => !x)}>
            {more ? 'Цөөн харуулах' : `Бусад арга (${rest.length})`}
          </button>
        )}
      </div>
      <div className="mpick__add">
        <input
          value={custom}
          onChange={(e) => setCustom(e.target.value)}
          onKeyDown={(e) => { if (e.key === 'Enter') { e.preventDefault(); add() } }}
          placeholder="+ Өөр арга нэмэх (ж: Кейс судлал)"
          maxLength={60}
          aria-label="Өөр арга нэмэх"
        />
        <button type="button" className="btn btn--ghost btn--sm" onClick={add} disabled={!custom.trim()}>Нэмэх</button>
      </div>
    </div>
  )
}
