import { useState, type FormEvent } from 'react'
import { api, ApiError, type Session } from '../api/client'

/** Odoogiin backend: angiin kod + bagshiin tulhuur (angi uusgehed neg udaa ugdug). */
export function LoginPage({ onLogin }: { onLogin: (s: Session) => void }) {
  const [classCode, setClassCode] = useState('')
  const [token, setToken] = useState('')
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const submit = async (e: FormEvent) => {
    e.preventDefault()
    const s = { classCode: classCode.trim().toUpperCase(), token: token.trim() }
    if (!s.classCode || !s.token) {
      setError('Ангийн код болон багшийн түлхүүрээ оруулна уу.')
      return
    }
    setBusy(true)
    setError(null)
    try {
      await api.classroom(s)
      onLogin(s)
    } catch (err) {
      setError(err instanceof ApiError && err.status === 401 ? 'Ангийн код эсвэл багшийн түлхүүр буруу байна.' : err instanceof Error ? err.message : 'Алдаа гарлаа')
    } finally {
      setBusy(false)
    }
  }

  return (
    <div className="login">
      <div className="login__art" aria-hidden>
        <img src="/favicon.svg" alt="" width={72} height={72} />
        <h1>EduIsland</h1>
        <p>Багшийн виртуал анги</p>
      </div>
      <form className="login__form card" onSubmit={submit} noValidate>
        <h2>Нэвтрэх</h2>
        <label className="field">
          <span>Ангийн код</span>
          <input value={classCode} onChange={(e) => setClassCode(e.target.value)} placeholder="ж: 8А-4821" autoComplete="username" autoFocus />
        </label>
        <label className="field">
          <span>Багшийн түлхүүр</span>
          <input type="password" value={token} onChange={(e) => setToken(e.target.value)} autoComplete="current-password" />
        </label>
        {error && <div className="notice notice--error" role="alert">{error}</div>}
        <button type="submit" className="btn btn--primary btn--block" disabled={busy}>
          {busy ? 'Шалгаж байна…' : 'Нэвтрэх'}
        </button>
        <p className="muted small">Түлхүүрийг анги үүсгэх үед нэг удаа өгдөг. Зөвхөн энэ хөтчийн tab-д хадгалагдана.</p>
      </form>
    </div>
  )
}
