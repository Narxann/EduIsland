// Admin: bagsh, angi, suragchiin burtgel, elselt. Hicheeliin aguulga, daalgavar, dund handahgui.
import { useCallback, useEffect, useState, type FormEvent } from 'react'
import { api, type Account } from '../../api/client'
import type { AdminClass, AdminTeacher, EnrollmentStatus, EnrollmentStudent } from '../../api/types'
import { formatDateTime } from '../../lib/format'

type Tab = 'teachers' | 'classes' | 'students'
const STATUS_LABEL: Record<EnrollmentStatus, string> = { pending: 'Хүлээгдэж буй', active: 'Идэвхтэй', rejected: 'Татгалзсан', removed: 'Хасагдсан' }

export function AdminApp({ account, onLogout }: { account: Account; onLogout: () => void }) {
  const [tab, setTab] = useState<Tab>('teachers')
  const [teachers, setTeachers] = useState<AdminTeacher[]>([])
  const [classes, setClasses] = useState<AdminClass[]>([])
  const [error, setError] = useState<string | null>(null)
  const [secret, setSecret] = useState<{ who: string; pw: string } | null>(null)
  const tok = account.token

  const load = useCallback(async () => {
    try {
      const [t, c] = await Promise.all([api.adminTeachers(tok), api.adminClasses(tok)])
      setTeachers(t)
      setClasses(c)
      setError(null)
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    }
  }, [tok])
  useEffect(() => {
    void load()
  }, [load])

  const act = async (fn: () => Promise<unknown>) => {
    try {
      await fn()
      await load()
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    }
  }

  return (
    <div className="shell">
      <aside className="sidebar">
        <div className="brand">
          <img src="/favicon.svg" alt="" width={34} height={34} />
          <span><strong>EduIsland</strong><small>Админ</small></span>
        </div>
        <nav className="nav" aria-label="Админ цэс">
          {([['teachers', 'Багш нар'], ['classes', 'Ангиуд'], ['students', 'Сурагч ба элсэлт']] as const).map(([id, l]) => (
            <a key={id} href={`#/admin/${id}`} className={`nav__item${tab === id ? ' is-active' : ''}`} onClick={(e) => { e.preventDefault(); setTab(id) }}>
              <span>{l}</span>
            </a>
          ))}
        </nav>
        <div className="sidebar__foot">
          <div className="class-chip"><span className="class-chip__name">{account.user.display_name}</span><span className="mono">{account.user.username} · админ</span></div>
          <button type="button" className="btn btn--ghost btn--block" onClick={onLogout}>Гарах</button>
        </div>
      </aside>
      <main className="main">
        <div className="page page--wide">
          {error && <div className="notice notice--error">{error}</div>}
          <div className="notice notice--soft">Админ багш, анги, сурагчийн бүртгэл, элсэлтийг удирдана. Хичээлийн агуулга, даалгавар, дүнд хандахгүй.</div>
          {tab === 'teachers' && <Teachers teachers={teachers} classes={classes} tok={tok} meId={account.user.teacher_id} act={act} onSecret={setSecret} />}
          {tab === 'classes' && <Classes teachers={teachers} classes={classes} tok={tok} act={act} />}
          {tab === 'students' && <Students classes={classes} tok={tok} onError={setError} />}
        </div>
      </main>
      {secret && (
        <div className="modal" role="dialog" aria-modal="true" aria-labelledby="pw-title">
          <div className="modal__box card">
            <h2 id="pw-title">Түр нууц үг</h2>
            <p className="small"><strong>{secret.who}</strong>-д энэ нууц үгийг өгнө үү. Энэ цонхыг хаасны дараа дахин харах боломжгүй. Багш анх нэвтрэхдээ солино.</p>
            <p className="secret mono">{secret.pw}</p>
            <div className="form-actions">
              <button type="button" className="btn btn--ghost" onClick={() => void navigator.clipboard?.writeText(secret.pw)}>Хуулах</button>
              <button type="button" className="btn btn--primary" onClick={() => setSecret(null)}>Хадгалсан, хаах</button>
            </div>
          </div>
        </div>
      )}
    </div>
  )
}

function Teachers({ teachers, classes, tok, meId, act, onSecret }: {
  teachers: AdminTeacher[]; classes: AdminClass[]; tok: string; meId: string
  act: (fn: () => Promise<unknown>) => Promise<void>; onSecret: (s: { who: string; pw: string }) => void
}) {
  const [u, setU] = useState('')
  const [n, setN] = useState('')
  const [role, setRole] = useState<'teacher' | 'admin'>('teacher')
  const submit = (e: FormEvent) => {
    e.preventDefault()
    void act(async () => {
      const t = await api.adminCreateTeacher(tok, u.trim(), n.trim(), role)
      if (t.temporary_password) onSecret({ who: t.display_name, pw: t.temporary_password })
      setU('')
      setN('')
    })
  }
  const cname = (code: string) => classes.find((c) => c.class_code === code)?.name ?? code
  return (
    <>
      <header className="page__head"><h1>Багш нар</h1></header>
      <form className="card form-row" onSubmit={submit}>
        <label className="field"><span>Нэвтрэх нэр</span><input value={u} onChange={(e) => setU(e.target.value)} placeholder="bat.bold" pattern="[a-zA-Z0-9._\-]{3,60}" /></label>
        <label className="field field--grow"><span>Нэр</span><input value={n} onChange={(e) => setN(e.target.value)} placeholder="Б. Болд" /></label>
        <label className="field"><span>Эрх</span><select value={role} onChange={(e) => setRole(e.target.value as 'teacher' | 'admin')}><option value="teacher">Багш</option><option value="admin">Админ</option></select></label>
        <button type="submit" className="btn btn--primary align-end" disabled={u.trim().length < 3 || !n.trim()}>Бүртгэх</button>
      </form>
      <div className="card card--flush">
        <table className="table table--list">
          <thead><tr><th>Нэр</th><th>Нэвтрэх нэр</th><th>Эрх</th><th>Ангиуд</th><th>Төлөв</th><th /></tr></thead>
          <tbody>
            {teachers.map((t) => (
              <tr key={t.teacher_id}>
                <td><strong>{t.display_name}</strong></td>
                <td className="mono">{t.username}</td>
                <td>{t.role === 'admin' ? 'Админ' : 'Багш'}</td>
                <td>{t.classes.map(cname).join(', ') || '—'}</td>
                <td>{t.active ? <span className="tag tag--ok">Идэвхтэй</span> : <span className="tag">Идэвхгүй</span>}{t.must_change_password && <span className="tag tag--inline">түр нууц үг</span>}</td>
                <td className="btn-row">
                  <button type="button" className="btn btn--ghost btn--sm" onClick={() => void act(async () => { const r = await api.adminPatchTeacher(tok, t.teacher_id, { reset_password: true }); if (r.temporary_password) onSecret({ who: r.display_name, pw: r.temporary_password }) })}>Нууц үг сэргээх</button>
                  {t.teacher_id !== meId && (
                    <button type="button" className="btn btn--ghost btn--sm" onClick={() => void act(() => api.adminPatchTeacher(tok, t.teacher_id, { active: !t.active }))}>{t.active ? 'Идэвхгүй болгох' : 'Идэвхжүүлэх'}</button>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </>
  )
}

function Classes({ teachers, classes, tok, act }: { teachers: AdminTeacher[]; classes: AdminClass[]; tok: string; act: (fn: () => Promise<unknown>) => Promise<void> }) {
  const [name, setName] = useState('')
  const [grade, setGrade] = useState(8)
  const [ids, setIds] = useState<string[]>([])
  const [edit, setEdit] = useState<string | null>(null)
  const [editIds, setEditIds] = useState<string[]>([])
  const tl = teachers.filter((t) => t.role === 'teacher')
  const tname = (id: string) => teachers.find((t) => t.teacher_id === id)?.display_name ?? id
  const toggle = (arr: string[], id: string) => (arr.includes(id) ? arr.filter((x) => x !== id) : [...arr, id])
  return (
    <>
      <header className="page__head"><h1>Ангиуд</h1></header>
      <form className="card form" onSubmit={(e) => { e.preventDefault(); void act(async () => { await api.adminCreateClass(tok, name.trim(), grade, ids); setName(''); setIds([]) }) }}>
        <div className="form-row">
          <label className="field"><span>Ангийн нэр</span><input value={name} onChange={(e) => setName(e.target.value)} placeholder="8А" maxLength={20} /></label>
          <label className="field field--sm"><span>Анги</span><input type="number" min={1} max={12} value={grade} onChange={(e) => setGrade(Number(e.target.value) || 8)} /></label>
          <button type="submit" className="btn btn--primary align-end" disabled={!name.trim()}>Анги үүсгэх</button>
        </div>
        <div className="pick-grid">
          {tl.map((t) => <label key={t.teacher_id} className={`pick${ids.includes(t.teacher_id) ? ' is-on' : ''}`}><input type="checkbox" checked={ids.includes(t.teacher_id)} onChange={() => setIds(toggle(ids, t.teacher_id))} /> {t.display_name}</label>)}
        </div>
        <p className="muted small">Шинэ ангид сурагчийн элсэлтийг анхнаасаа багш батална. Ангийн кодыг сурагчдад өгч тоглоомд оруулна.</p>
      </form>
      <div className="card card--flush">
        <table className="table table--list">
          <thead><tr><th>Анги</th><th>Код</th><th>Багш</th><th>Сурагч</th><th>Хүлээгдэж буй</th><th /></tr></thead>
          <tbody>
            {classes.map((c) => (
              <tr key={c.class_code}>
                <td><strong>{c.name}</strong> <span className="muted small">{c.grade}-р анги</span></td>
                <td className="mono">{c.class_code}</td>
                <td>
                  {edit === c.class_code ? (
                    <div className="pick-grid pick-grid--sm">
                      {tl.map((t) => <label key={t.teacher_id} className={`pick${editIds.includes(t.teacher_id) ? ' is-on' : ''}`}><input type="checkbox" checked={editIds.includes(t.teacher_id)} onChange={() => setEditIds(toggle(editIds, t.teacher_id))} /> {t.display_name}</label>)}
                    </div>
                  ) : (c.teacher_ids.map(tname).join(', ') || <span className="muted">Багшгүй</span>)}
                </td>
                <td>{c.counts.active}</td>
                <td>{c.counts.pending ? <span className="tag tag--warn">{c.counts.pending}</span> : 0}</td>
                <td className="btn-row">
                  {edit === c.class_code ? (
                    <>
                      <button type="button" className="btn btn--primary btn--sm" onClick={() => void act(async () => { await api.adminClassTeachers(tok, c.class_code, editIds); setEdit(null) })}>Хадгалах</button>
                      <button type="button" className="btn btn--ghost btn--sm" onClick={() => setEdit(null)}>Болих</button>
                    </>
                  ) : (
                    <button type="button" className="btn btn--ghost btn--sm" onClick={() => { setEdit(c.class_code); setEditIds(c.teacher_ids) }}>Багш оноох</button>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </>
  )
}

function Students({ classes, tok, onError }: { classes: AdminClass[]; tok: string; onError: (e: string) => void }) {
  const [rows, setRows] = useState<EnrollmentStudent[]>([])
  const [cls, setCls] = useState('')
  const [st, setSt] = useState<string>('pending')
  const [q, setQ] = useState('')
  const load = useCallback(async () => {
    try {
      setRows(await api.adminStudents(tok, { class_code: cls, status: st, q }))
    } catch (e) {
      onError(e instanceof Error ? e.message : 'Алдаа')
    }
  }, [tok, cls, st, q, onError])
  useEffect(() => {
    void load()
  }, [load])
  const act = async (fn: () => Promise<unknown>) => {
    try {
      await fn()
      await load()
    } catch (e) {
      onError(e instanceof Error ? e.message : 'Алдаа')
    }
  }
  return (
    <>
      <header className="page__head"><h1>Сурагч ба элсэлт</h1></header>
      <div className="card form-row">
        <label className="field"><span>Анги</span><select value={cls} onChange={(e) => setCls(e.target.value)}><option value="">Бүгд</option>{classes.map((c) => <option key={c.class_code} value={c.class_code}>{c.name} ({c.class_code})</option>)}</select></label>
        <label className="field"><span>Төлөв</span><select value={st} onChange={(e) => setSt(e.target.value)}><option value="">Бүгд</option>{(Object.keys(STATUS_LABEL) as EnrollmentStatus[]).map((k) => <option key={k} value={k}>{STATUS_LABEL[k]}</option>)}</select></label>
        <label className="field field--grow"><span>Хайх</span><input value={q} onChange={(e) => setQ(e.target.value)} placeholder="Нэр эсвэл код" /></label>
      </div>
      <div className="card card--flush">
        <table className="table table--list">
          <thead><tr><th>Нэр</th><th>Код</th><th>Анги</th><th>Төлөв</th><th>Хүсэлт</th><th>Үйлдэл</th></tr></thead>
          <tbody>
            {rows.length === 0 && <tr><td colSpan={6} className="muted">Сурагч олдсонгүй.</td></tr>}
            {rows.map((s) => (
              <tr key={s.student_code}>
                <td><strong>{s.nickname || '—'}</strong></td>
                <td className="mono">{s.student_code}</td>
                <td>{s.class_name} <span className="muted small mono">{s.class_code}</span></td>
                <td><span className={`tag ${s.status === 'active' ? 'tag--ok' : s.status === 'pending' ? 'tag--warn' : ''}`}>{STATUS_LABEL[s.status]}</span></td>
                <td className="small">{s.requested_at ? formatDateTime(s.requested_at) : '—'}</td>
                <td className="btn-row">
                  {s.status !== 'active' && <button type="button" className="btn btn--primary btn--sm" onClick={() => void act(() => api.adminStudentStatus(tok, s.student_code, 'active'))}>{s.status === 'pending' ? 'Батлах' : 'Сэргээх'}</button>}
                  {s.status === 'pending' && <button type="button" className="btn btn--ghost btn--sm" onClick={() => void act(() => api.adminStudentStatus(tok, s.student_code, 'rejected'))}>Татгалзах</button>}
                  {s.status === 'active' && <button type="button" className="btn btn--ghost btn--sm" onClick={() => void act(() => api.adminStudentStatus(tok, s.student_code, 'removed'))}>Хасах</button>}
                  <select className="mini-select" value="" aria-label="Анги шилжүүлэх" onChange={(e) => e.target.value && void act(() => api.adminTransfer(tok, s.student_code, e.target.value))}>
                    <option value="">Шилжүүлэх…</option>
                    {classes.filter((c) => c.class_code !== s.class_code).map((c) => <option key={c.class_code} value={c.class_code}>{c.name}</option>)}
                  </select>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </>
  )
}
