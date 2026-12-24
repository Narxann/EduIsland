import { PasswordInput } from './PasswordInput'
import { useState, type FormEvent } from 'react'
import { api, ApiError, type Account, type Session } from '../api/client'

interface Props {
  onAccount: (a: Account) => void
  onLegacy: (s: Session) => void
}

/** Nevtreh: (1) bagshiin burtgel (admin uusgesen), (2) huuchin angiin kod + tulhuur. */
export function LoginPage({ onAccount, onLegacy }: Props) {
  const [mode, setMode] = useState<'account' | 'legacy'>('account')
  const [a, setA] = useState('')
  const [b, setB] = useState('')
  const [busy, setBusy] = useState(false)
  const [slow, setSlow] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const submit = async (e: FormEvent) => {
    e.preventDefault()
    if (!a.trim() || !b.trim()) return setError(mode === 'account' ? 'Нэвтрэх нэр, нууц үгээ оруулна уу.' : 'Ангийн код болон багшийн түлхүүрээ оруулна уу.')
    setBusy(true)
    setError(null)
    // 4 sec-ees urt bol server untaj baisan (Render unegui) gej haruulna
    const t = window.setTimeout(() => setSlow(true), 4000)
    try {
      if (mode === 'account') {
        const r = await api.login(a.trim(), b)
        const me = await api.me(r.token)
        onAccount({ token: r.token, user: me.user, classes: me.classes })
      } else {
        const s: Session = { classCode: a.trim().toUpperCase(), token: b.trim(), mode: 'legacy' }
        await api.classroom(s)
        onLegacy(s)
      }
    } catch (err) {
      setError(
        err instanceof ApiError && err.status === 401
          ? mode === 'account'
            ? 'Нэвтрэх нэр эсвэл нууц үг буруу байна.'
            : 'Ангийн код эсвэл багшийн түлхүүр буруу байна.'
          : err instanceof Error
            ? err.message
            : 'Алдаа гарлаа',
      )
    } finally {
      window.clearTimeout(t)
      setSlow(false)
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
        <div className="segmented" role="tablist">
          <button type="button" role="tab" aria-selected={mode === 'account'} className={mode === 'account' ? 'is-active' : ''} onClick={() => { setMode('account'); setError(null); setA(''); setB('') }}>
            Багшийн бүртгэл
          </button>
          <button type="button" role="tab" aria-selected={mode === 'legacy'} className={mode === 'legacy' ? 'is-active' : ''} onClick={() => { setMode('legacy'); setError(null); setA(''); setB('') }}>
            Ангийн түлхүүр
          </button>
        </div>
        <label className="field">
          <span>{mode === 'account' ? 'Нэвтрэх нэр' : 'Ангийн код'}</span>
          <input value={a} onChange={(e) => setA(e.target.value)} placeholder={mode === 'account' ? 'ж: bat.bold' : 'ж: 8А-4821'} autoComplete="username" autoFocus />
        </label>
        <label className="field">
          <span>{mode === 'account' ? 'Нууц үг' : 'Багшийн түлхүүр'}</span>
          <PasswordInput value={b} onChange={setB} autoComplete="current-password" label={mode === 'account' ? 'Нууц үг' : 'Түлхүүр'} />
        </label>
        {error && <div className="notice notice--error" role="alert">{error}</div>}
        <button type="submit" className="btn btn--primary btn--block" disabled={busy}>
          {busy ? (slow ? 'Сервер асч байна… (1 минут хүртэл)' : 'Шалгаж байна…') : 'Нэвтрэх'}
        </button>
        <p className="muted small">
          {mode === 'account'
            ? 'Багшийн бүртгэлийг сургуулийн админ үүсгэнэ. Нэвтрэлт зөвхөн энэ tab-д хадгалагдана.'
            : 'Хуучин аргаар үүсгэсэн анги: түлхүүрийг анги үүсгэх үед нэг удаа өгдөг.'}
        </p>
      </form>
    </div>
  )
}

export function ChangePasswordPage({ account, onDone, onLogout }: { account: Account; onDone: () => void; onLogout: () => void }) {
  const [oldPw, setOld] = useState('')
  const [pw, setPw] = useState('')
  const [pw2, setPw2] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const submit = async (e: FormEvent) => {
    e.preventDefault()
    if (pw.length < 8) return setError('Шинэ нууц үг 8-аас дээш тэмдэгттэй байна.')
    if (pw !== pw2) return setError('Шинэ нууц үг таарахгүй байна.')
    setBusy(true)
    try {
      await api.changePassword(account.token, oldPw, pw)
      onDone()
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Алдаа')
    } finally {
      setBusy(false)
    }
  }
  return (
    <div className="login login--single">
      <form className="login__form card" onSubmit={submit} noValidate>
        <h2>Нууц үг солих</h2>
        <p className="muted small">{account.user.display_name}, админы өгсөн түр нууц үгээ өөрийн нууц үгээр солино уу.</p>
        <label className="field"><span>Түр нууц үг</span><PasswordInput value={oldPw} onChange={setOld} autoComplete="current-password" label="Түр нууц үг" /></label>
        <label className="field"><span>Шинэ нууц үг (8+ тэмдэгт)</span><PasswordInput value={pw} onChange={setPw} autoComplete="new-password" label="Шинэ нууц үг" /></label>
        <label className="field"><span>Шинэ нууц үг дахин</span><PasswordInput value={pw2} onChange={setPw2} autoComplete="new-password" label="Шинэ нууц үг" /></label>
        {error && <div className="notice notice--error" role="alert">{error}</div>}
        <button type="submit" className="btn btn--primary btn--block" disabled={busy}>Хадгалах</button>
        <button type="button" className="btn btn--ghost btn--block" onClick={onLogout}>Гарах</button>
      </form>
    </div>
  )
}
