// Bagsh: angiin elselt - huleegdej bui huselt batlah/tatgalzah, suragch garaar nemeh, hasah, "bagsh batlah" tohirgoo.
import { useCallback, useEffect, useState } from 'react'
import { api, type Session } from '../../api/client'
import type { EnrollmentStatus, EnrollmentStudent } from '../../api/types'
import { formatDateTime } from '../../lib/format'

const STATUS_LABEL: Record<EnrollmentStatus, string> = { pending: 'Хүлээгдэж буй', active: 'Идэвхтэй', rejected: 'Татгалзсан', removed: 'Хасагдсан' }

export function EnrollmentPanel({ session }: { session: Session }) {
  const [rows, setRows] = useState<EnrollmentStudent[] | null>(null)
  const [approval, setApproval] = useState(false)
  const [name, setName] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [info, setInfo] = useState<string | null>(null)
  const [confirm, setConfirm] = useState<EnrollmentStudent | null>(null)

  const load = useCallback(async () => {
    try {
      const r = await api.enrollment(session)
      setRows(r.students)
      setApproval(r.join_approval)
      setError(null)
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    }
  }, [session])
  useEffect(() => {
    void load()
  }, [load])

  if (session.mode !== 'account') {
    return (
      <section className="card">
        <h3>Элсэлт</h3>
        <p className="muted small">Элсэлтийн хүсэлт батлах, сурагч гараар нэмэх нь багшийн бүртгэлээр нэвтэрсэн үед ажиллана. Ангийн түлхүүрээр нэвтэрсэн тул энэ хэсэг идэвхгүй.</p>
      </section>
    )
  }

  const act = async (fn: () => Promise<unknown>, msg?: string) => {
    try {
      await fn()
      if (msg) setInfo(msg)
      await load()
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    }
  }

  const by = (st: EnrollmentStatus) => (rows ?? []).filter((r) => r.status === st)
  const pending = by('pending')
  return (
    <section className="card enroll" aria-label="Элсэлт">
      <div className="row-between">
        <h3>Элсэлт · Ангийн код <span className="mono class-code">{session.classCode}</span></h3>
        <label className="check small">
          <input type="checkbox" checked={approval} onChange={(e) => act(() => api.setJoinApproval(session, e.target.checked))} /> Шинэ сурагчийг багш батална
        </label>
      </div>
      <p className="muted small">Сурагч тоглоомд ангийн кодоо оруулаад анхны дасгалаа синк хийхэд хүсэлт ирнэ. Хүсэлт хүлээгдэж байх хугацаанд сурагчийн дасгал хадгалагдсаар байна.</p>
      {error && <div className="notice notice--error">{error}</div>}
      {info && <div className="notice notice--soft">{info}</div>}

      <h4>Хүлээгдэж буй хүсэлт ({pending.length})</h4>
      {pending.length === 0 ? <div className="empty">Хүсэлт алга.</div> : (
        <ul className="list">
          {pending.map((s) => (
            <li key={s.student_code}>
              <span><strong>{s.nickname || 'Нэргүй'}</strong><span className="muted small block">{s.student_code} · {s.requested_at ? formatDateTime(s.requested_at) : ''}</span></span>
              <span className="btn-row">
                <button type="button" className="btn btn--primary btn--sm" onClick={() => act(() => api.decide(session, s.student_code, 'active'), `${s.nickname} ангид нэмэгдлээ.`)}>Батлах</button>
                <button type="button" className="btn btn--ghost btn--sm" onClick={() => act(() => api.decide(session, s.student_code, 'rejected'))}>Татгалзах</button>
              </span>
            </li>
          ))}
        </ul>
      )}

      <h4>Сурагч гараар нэмэх</h4>
      <form className="form-row" onSubmit={(e) => { e.preventDefault(); if (name.trim()) void act(() => api.addStudent(session, name.trim()), `"${name.trim()}" нэмэгдлээ. Сурагч тоглоомд яг энэ нэрээр, ${session.classCode} кодоор ороход бүртгэл холбогдоно.`).then(() => setName('')) }}>
        <label className="field field--grow"><span>Тоглоомын нэр</span><input value={name} onChange={(e) => setName(e.target.value)} maxLength={30} placeholder="ж: Тэмүүлэн" /></label>
        <button type="submit" className="btn btn--ghost align-end" disabled={!name.trim()}>Нэмэх</button>
      </form>

      <h4>Ангийн сурагчид ({by('active').length})</h4>
      <table className="table">
        <thead><tr><th>Нэр</th><th>Код</th><th>Төлөв</th><th /></tr></thead>
        <tbody>
          {[...by('active'), ...by('rejected'), ...by('removed')].map((s) => (
            <tr key={s.student_code}>
              <td>{s.nickname || '—'} {s.manual && <span className="tag tag--inline">тоглоомд нэвтрээгүй</span>}</td>
              <td className="mono">{s.student_code}</td>
              <td><span className={`tag ${s.status === 'active' ? 'tag--ok' : ''}`}>{STATUS_LABEL[s.status]}</span></td>
              <td>
                {s.status === 'active' ? (
                  <button type="button" className="btn btn--ghost btn--sm" onClick={() => setConfirm(s)}>Хасах</button>
                ) : (
                  <button type="button" className="btn btn--ghost btn--sm" onClick={() => act(() => api.decide(session, s.student_code, 'active'))}>Сэргээх</button>
                )}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
      {confirm && (
        <div className="modal" role="dialog" aria-modal="true" aria-labelledby="rm-title">
          <div className="modal__box card">
            <h2 id="rm-title">Сурагчийг ангиас хасах уу?</h2>
            <p className="small"><strong>{confirm.nickname}</strong> виртуал анги, самбар, даалгавраас харагдахгүй болно. Дасгалын өгөгдөл устахгүй, дараа нь "Сэргээх" боломжтой.</p>
            <div className="form-actions">
              <button type="button" className="btn btn--ghost" onClick={() => setConfirm(null)}>Болих</button>
              <button type="button" className="btn btn--primary" onClick={() => { const c = confirm; setConfirm(null); void act(() => api.decide(session, c.student_code, 'removed')) }}>Хасах</button>
            </div>
          </div>
        </div>
      )}
    </section>
  )
}
