// Nuuts vg oruulah talbar: nvd deer darj haruulah / nuuh (huvaaltsdag komp'yuter deer analdahaas sergiilne)
import { useState } from 'react'

interface Props {
  value: string
  onChange: (v: string) => void
  autoComplete: string
  label?: string
}

export function PasswordInput({ value, onChange, autoComplete, label = 'нууц үг' }: Props) {
  const [show, setShow] = useState(false)
  return (
    <span className="pw-input">
      <input type={show ? 'text' : 'password'} value={value} onChange={(e) => onChange(e.target.value)} autoComplete={autoComplete} spellCheck={false} />
      <button
        type="button"
        className="pw-input__toggle"
        aria-label={show ? `${label} нуух` : `${label} харуулах`}
        aria-pressed={show}
        title={show ? 'Нуух' : 'Харуулах'}
        onClick={() => setShow((v) => !v)}
      >
        <svg viewBox="0 0 20 20" aria-hidden width="18" height="18">
          <path d="M1.5 10S4.5 4 10 4s8.5 6 8.5 6-3 6-8.5 6-8.5-6-8.5-6z" fill="none" stroke="currentColor" strokeWidth="1.5" />
          <circle cx="10" cy="10" r="2.6" fill="none" stroke="currentColor" strokeWidth="1.5" />
          {show && <path d="M3 17L17 3" stroke="currentColor" strokeWidth="1.5" />}
        </svg>
      </button>
    </span>
  )
}
