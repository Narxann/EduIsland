import { useCallback, useEffect, useState } from 'react'
import { api, type Session } from '../../api/client'
import type { Assignment, AssignmentDetail, ClassInfo, ClassroomStudent, Group } from '../../api/types'
import { CopyToClass } from './CopyToClass'
import { formatDateTime, formatPercent, subjectName } from '../../lib/format'
import { KIND_LABEL, STATUS_LABEL, STATUS_TONE, targetText } from './labels'

interface Props {
  session: Session
  id: string
  students: ClassroomStudent[]
  groups: Group[]
  onBack: () => void
  onEdit: (a: Assignment) => void
  classes: ClassInfo[]
}

/** Daalgavriin delgerengui: suragch bureer guitsetgel, hariult shalgaj dungleh. */
export function AssignmentDetailView({ session, id, students, groups, onBack, onEdit, classes }: Props) {
  const [d, setD] = useState<AssignmentDetail | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [open, setOpen] = useState<string | null>(null)
  const [scores, setScores] = useState<Record<string, (number | null)[]>>({})
  const [busy, setBusy] = useState(false)

  const load = useCallback(async () => {
    try {
      setD(await api.assignment(session, id))
      setError(null)
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    }
  }, [session, id])
  useEffect(() => {
    void load()
  }, [load])

  const act = async (fn: () => Promise<unknown>, back = false) => {
    setBusy(true)
    try {
      await fn()
      if (back) onBack()
      else await load()
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    } finally {
      setBusy(false)
    }
  }

  if (!d) {
    return (
      <div className="page page--wide">
        <button type="button" className="btn btn--ghost back" onClick={onBack}>← Даалгаврууд</button>
        {error ? <div className="notice notice--error">{error}</div> : <div className="skeleton-list"><span /><span /></div>}
      </div>
    )
  }

  const saveReview = (code: string, n: number) => {
    const sc = scores[code] ?? Array.from({ length: n }, () => null)
    return act(() => api.review(session, d.assignment_id, code, sc))
  }

  return (
    <div className="page page--wide">
      <button type="button" className="btn btn--ghost back" onClick={onBack}>← Даалгаврууд</button>
      <header className="page__head">
        <h1>{d.title}</h1>
        <span className={`tag ${d.status === 'published' ? 'tag--ok' : ''}`}>{d.status === 'draft' ? 'Ноорог' : d.status === 'published' ? 'Идэвхтэй' : 'Архив'}</span>
        <span className="spacer" />
        {d.status === 'draft' && (
          <>
            <button type="button" className="btn btn--ghost" onClick={() => act(() => api.deleteAssignment(session, d.assignment_id), true)} disabled={busy}>Устгах</button>
            <button type="button" className="btn btn--primary" onClick={() => onEdit(d)}>Засах / илгээх</button>
          </>
        )}
        {d.status === 'published' && (
          <button type="button" className="btn btn--ghost" onClick={() => act(() => api.archiveAssignment(session, d.assignment_id))} disabled={busy}>Архивлах</button>
        )}
      </header>
      {error && <div className="notice notice--error">{error}</div>}
      <CopyToClass session={session} a={d} classes={classes} />
      <section className="card">
        <dl className="kv">
          <dt>Төрөл</dt>
          <dd>{KIND_LABEL[d.kind]}{d.source === 'ai' ? ' · AI ноорог (багш баталсан)' : ''}</dd>
          {d.kind === 'game_level' && (<><dt>Түвшин</dt><dd>{subjectName(d.subject)} {d.chapter}.{d.room}</dd></>)}
          <dt>Хэнд</dt>
          <dd>{targetText(d, students, groups)}</dd>
          <dt>Хугацаа</dt>
          <dd>{d.deadline ? formatDateTime(d.deadline) : 'Хугацаагүй'} {d.overdue && <span className="tag tag--warn">өнгөрсөн</span>}</dd>
          {d.instructions && (<><dt>Заавар</dt><dd>{d.instructions}</dd></>)}
          {d.status !== 'draft' && (<><dt>Гүйцэтгэл</dt><dd>{d.done_count}/{d.target_count} ({formatPercent(d.completion)})</dd></>)}
        </dl>
      </section>

      {d.kind === 'custom' && (
        <section className="card">
          <h3>Асуултууд</h3>
          <ol className="q-list">
            {d.questions.map((q, i) => (
              <li key={i}>
                {q.text}
                <span className="muted small block">Зөв хариулт: <strong>{q.answer || '— (гараар шалгана)'}</strong> · {q.score} оноо{q.options.length ? ` · Сонголт: ${q.options.join(' / ')}` : ''}</span>
              </li>
            ))}
          </ol>
        </section>
      )}

      {d.status !== 'draft' && (
        <section className="card card--flush">
          <table className="table table--list">
            <thead>
              <tr><th>Сурагч</th><th>Төлөв</th><th>{d.kind === 'custom' ? 'Оноо' : 'Дасгал'}</th><th>Хугацаа</th><th /></tr>
            </thead>
            <tbody>
              {d.per_student.map((p) => {
                const sub = p.submission
                const isOpen = open === p.student_code
                return [
                  <tr key={p.student_code}>
                    <td><strong>{p.nickname || p.student_code}</strong></td>
                    <td><span className={`tag ${STATUS_TONE[p.status]}`}>{STATUS_LABEL[p.status]}</span></td>
                    <td>{d.kind === 'custom' ? (sub ? `${sub.total_score}/${d.total_score}` : '—') : (p.attempts ?? 0)}</td>
                    <td>{p.completed_at ? formatDateTime(p.completed_at) : '—'}</td>
                    <td>{sub && <button type="button" className="btn btn--ghost btn--sm" onClick={() => setOpen(isOpen ? null : p.student_code)}>{isOpen ? 'Хаах' : 'Хариулт'}</button>}</td>
                  </tr>,
                  isOpen && sub ? (
                    <tr key={p.student_code + '-x'} className="row-expand">
                      <td colSpan={5}>
                        <div className="stack stack--tight">
                          {sub.answers.map((a, i) => {
                            const q = d.questions[i]
                            const cur = scores[p.student_code]?.[i]
                            return (
                              <div key={i} className="attempt">
                                <div className="attempt__head">
                                  <strong>{i + 1}. {q?.text}</strong>
                                </div>
                                <dl className="kv kv--tight">
                                  <dt>Сурагчийн хариулт</dt>
                                  <dd><strong>{a.answer || '(хоосон)'}</strong></dd>
                                  <dt>Зөв хариулт</dt>
                                  <dd>{q?.answer || '—'}</dd>
                                  <dt>Автомат</dt>
                                  <dd>
                                    {a.auto_correct ? <span className="tag tag--ok">Таарсан · {a.score}</span> : a.needs_review ? <span className="tag tag--warn">Таараагүй — шалгана уу</span> : <span className="tag">0</span>}
                                    {a.teacher_score != null && <span className="tag tag--academy">Багш: {a.teacher_score}</span>}
                                  </dd>
                                </dl>
                                <label className="field field--sm inline-field">
                                  <span>Багшийн оноо (0–{q?.score ?? 0})</span>
                                  <input
                                    type="number"
                                    min={0}
                                    max={q?.score ?? 0}
                                    step={0.5}
                                    value={cur ?? ''}
                                    placeholder={String(a.teacher_score ?? a.score)}
                                    onChange={(e) => {
                                      const v = e.target.value === '' ? null : Number(e.target.value)
                                      setScores((s) => {
                                        const arr = [...(s[p.student_code] ?? Array.from({ length: sub.answers.length }, () => null))]
                                        arr[i] = v
                                        return { ...s, [p.student_code]: arr }
                                      })
                                    }}
                                  />
                                </label>
                              </div>
                            )
                          })}
                          <div className="form-actions">
                            <span className="muted small">Хоосон үлдээсэн асуултад автомат оноо хэвээр үлдэнэ.</span>
                            <button type="button" className="btn btn--primary" onClick={() => saveReview(p.student_code, sub.answers.length)} disabled={busy}>Дүгнэлт хадгалах</button>
                          </div>
                        </div>
                      </td>
                    </tr>
                  ) : null,
                ]
              })}
            </tbody>
          </table>
        </section>
      )}
    </div>
  )
}
