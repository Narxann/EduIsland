// AI tuslah (Phase 5): tailan (too + graf + AI tailbar), asuult hariult.
// LLM ruu zuvhun negtgesen too ochno. AI dun uurchlohgui, daalgavar tarahgui.
import { useCallback, useEffect, useRef, useState } from 'react'
import { api, type Session } from '../../api/client'
import type { AiReport, Period } from '../../api/types'
import { formatDateTime, formatDuration, formatPercent } from '../../lib/format'
import { PERIODS } from '../classroom/panel/StudentPanel'
import { ActivityChart } from '../dashboard/DashboardPage'

const SUGGEST = [
  'Ангийн гүйцэтгэлийг товч тайлбарла',
  'Аль сэдэв хамгийн сул байна, яагаад?',
  'Энэ долоо хоногт ямар заах стратеги хэрэглэх вэ?',
  'Өмнөх долоо хоногтой харьцуулахад юу өөрчлөгдсөн бэ?',
]

function weekKey(ts: number) {
  const d = new Date(ts * 1000)
  const day = (d.getDay() + 6) % 7
  d.setHours(0, 0, 0, 0)
  d.setDate(d.getDate() - day)
  return d.getTime()
}

type Msg = { role: 'teacher' | 'assistant'; text: string; note?: string }

export function AiPage({ session, onGenerateAssignment }: { session: Session | null; onGenerateAssignment: () => void }) {
  const [reports, setReports] = useState<AiReport[]>([])
  const [open, setOpen] = useState<AiReport | null>(null)
  const [period, setPeriod] = useState<Period>('week')
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [msgs, setMsgs] = useState<Msg[]>([])
  const [q, setQ] = useState('')
  const [asking, setAsking] = useState(false)
  const endRef = useRef<HTMLDivElement>(null)

  const load = useCallback(async () => {
    if (!session) return
    try {
      setReports(await api.aiReports(session))
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    }
  }, [session])
  useEffect(() => {
    void load()
  }, [load])
  useEffect(() => {
    endRef.current?.scrollIntoView({ block: 'end' })
  }, [msgs])

  if (!session) {
    return (
      <div className="page">
        <header className="page__head"><h1>AI туслах</h1></header>
        <div className="notice">Тест fixture горимд AI туслах ажиллахгүй. Backend-тэй ангиар нэвтэрнэ үү.</div>
      </div>
    )
  }

  const thisWeek = reports.find((r) => r.kind === 'weekly' && weekKey(r.created_at) === weekKey(Date.now() / 1000))

  const make = async (kind: 'weekly' | 'manual') => {
    setBusy(true)
    setError(null)
    try {
      const r = await api.aiMakeReport(session, kind === 'weekly' ? 'week' : period, kind)
      setOpen(r)
      await load()
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    } finally {
      setBusy(false)
    }
  }

  const ask = async (text: string) => {
    const t = text.trim()
    if (t.length < 2 || asking) return
    const history = msgs.slice(-6).map(({ role, text }) => ({ role, text }))
    setMsgs((m) => [...m, { role: 'teacher', text: t }])
    setQ('')
    setAsking(true)
    try {
      const r = await api.aiAsk(session, t, period, history)
      setMsgs((m) => [...m, { role: 'assistant', text: r.answer, note: r.redacted ? 'Асуултад байсан сурагчийн нэрийг AI руу илгээхээс өмнө нуусан.' : undefined }])
    } catch (e) {
      setMsgs((m) => [...m, { role: 'assistant', text: e instanceof Error ? e.message : 'Алдаа', note: 'error' }])
    } finally {
      setAsking(false)
    }
  }

  return (
    <div className="page page--wide ai">
      <header className="page__head">
        <h1>AI туслах</h1>
        <span className="spacer" />
        <div className="segmented segmented--inline" role="radiogroup" aria-label="Хугацаа">
          {PERIODS.map((p) => (
            <button key={p.id} type="button" role="radio" aria-checked={period === p.id} className={period === p.id ? 'is-active' : ''} onClick={() => setPeriod(p.id)}>
              {p.label}
            </button>
          ))}
        </div>
      </header>
      <div className="notice notice--soft">
        AI руу зөвхөн ангийн нэгтгэсэн тоо (дундаж, сэдэв, хичээл) очно. Сурагчийн нэр, код илгээгдэхгүй. AI дүн өөрчлөх, даалгавар тараах эрхгүй, зөвхөн зөвлөгөө өгнө.
      </div>
      {error && <div className="notice notice--error">{error}</div>}
      <div className="ai-grid">
        <section className="card ai-reports">
          <div className="row-between">
            <h3>Тайлан</h3>
            <span className="muted small">{reports.length} хадгалсан</span>
          </div>
          <div className="form-actions form-actions--start">
            <button type="button" className="btn btn--primary" onClick={() => make('weekly')} disabled={busy}>
              {thisWeek ? '7 хоногийн тайланг шинэчлэх' : 'Энэ 7 хоногийн тайлан'}
            </button>
            <button type="button" className="btn btn--ghost" onClick={() => make('manual')} disabled={busy}>
              {PERIODS.find((p) => p.id === period)?.label} — тайлан гаргах
            </button>
            <button type="button" className="btn btn--ghost" onClick={onGenerateAssignment}>AI-аар даалгавар…</button>
          </div>
          {busy && <div className="skeleton-list"><span /></div>}
          <ul className="list report-list">
            {reports.map((r) => (
              <li key={r.report_id}>
                <button type="button" className="linkish" onClick={async () => setOpen(await api.aiReport(session, r.report_id))}>
                  {r.kind === 'weekly' ? '7 хоногийн тайлан' : `Тайлан · ${PERIODS.find((p) => p.id === r.period)?.label}`}
                </button>
                <span className="muted small">{formatDateTime(r.created_at)}</span>
              </li>
            ))}
            {reports.length === 0 && !busy && <li className="muted small">Тайлан хараахан гараагүй.</li>}
          </ul>
        </section>

        <section className="card ai-chat">
          <h3>Асуух</h3>
          <div className="chat">
            {msgs.length === 0 && (
              <div className="chips">
                {SUGGEST.map((s) => (
                  <button key={s} type="button" className="chip" onClick={() => ask(s)}>{s}</button>
                ))}
              </div>
            )}
            {msgs.map((m, i) => (
              <div key={i} className={`bubble bubble--${m.role}${m.note === 'error' ? ' bubble--error' : ''}`}>
                <p>{m.text}</p>
                {m.note && m.note !== 'error' && <span className="muted small">{m.note}</span>}
              </div>
            ))}
            {asking && <div className="bubble bubble--assistant"><p className="muted">Бодож байна…</p></div>}
            <div ref={endRef} />
          </div>
          <form className="chat__input" onSubmit={(e) => { e.preventDefault(); void ask(q) }}>
            <input value={q} onChange={(e) => setQ(e.target.value)} placeholder="Ангийн талаар асуух…" maxLength={1000} aria-label="Асуулт" />
            <button type="submit" className="btn btn--primary" disabled={asking || q.trim().length < 2}>Илгээх</button>
          </form>
        </section>
      </div>

      {open && <ReportView r={open} onClose={() => setOpen(null)} />}
    </div>
  )
}

function ReportView({ r, onClose }: { r: AiReport; onClose: () => void }) {
  const ref = useRef<HTMLElement>(null)
  useEffect(() => {
    ref.current?.scrollIntoView({ behavior: 'smooth', block: 'start' })
  }, [r.report_id])
  const s = r.stats
  const c = r.content
  return (
    <section ref={ref} className="card report" aria-label="Тайлан">
      <div className="row-between">
        <div>
          <h2>{r.kind === 'weekly' ? '7 хоногийн тайлан' : 'Ангийн тайлан'} · {PERIODS.find((p) => p.id === r.period)?.label}</h2>
          <span className="muted small">{formatDateTime(r.created_at)} · AI (Gemini) тайлбар + системийн тоо</span>
        </div>
        <span>
          <button type="button" className="btn btn--ghost btn--sm" onClick={() => window.print()}>Хэвлэх</button>{' '}
          <button type="button" className="btn btn--ghost btn--sm" onClick={onClose}>Хаах</button>
        </span>
      </div>
      {s && (
        <>
          <div className="kpi-row kpi-row--4">
            <div className="kpi"><span className="kpi__title">Идэвхтэй сурагч</span><span className="kpi__value">{s.overview.active_students}/{s.student_count}</span></div>
            <div className="kpi"><span className="kpi__title">Дасгал</span><span className="kpi__value">{s.overview.attempts}</span></div>
            <div className="kpi"><span className="kpi__title">Эхний оролдлогоор зөв</span><span className="kpi__value">{formatPercent(s.overview.first_try_acc)}</span></div>
            <div className="kpi"><span className="kpi__title">Суралцсан хугацаа</span><span className="kpi__value">{formatDuration(s.overview.active_sec)}</span></div>
          </div>
          {s.overview.attempts > 0 && <ActivityChart s={s.activity_series} />}
          {s.subjects.length > 0 && (
            <div className="bars">
              {s.subjects.map((x) => (
                <div key={x.subject} className="bars__row bars__row--wide">
                  <span className="bars__label">{x.name} · эхний оролдлогоор зөв</span>
                  <span className="bars__track bars__track--brass"><span style={{ width: `${(x.first_try_acc ?? 0) * 100}%` }} /></span>
                  <span className="bars__value">{formatPercent(x.first_try_acc)}</span>
                </div>
              ))}
            </div>
          )}
        </>
      )}
      <div className="report__text">
        {c.summary && <><h3>Дүгнэлт</h3><p>{c.summary}</p></>}
        {c.trends && <><h3>Чиг хандлага</h3><p>{c.trends}</p></>}
        {c.strengths.length > 0 && <><h3>Давуу тал</h3><ul>{c.strengths.map((x) => <li key={x}>{x}</li>)}</ul></>}
        {c.weaknesses.length > 0 && <><h3>Сул тал</h3><ul>{c.weaknesses.map((x) => <li key={x}>{x}</li>)}</ul></>}
        {c.strategies.length > 0 && <><h3>Заах стратеги</h3><ol>{c.strategies.map((x) => <li key={x}>{x}</li>)}</ol></>}
      </div>
      <p className="muted small">AI-ийн тайлбар алдаатай байж болно. Тоонуудыг систем тооцсон, AI өөрчлөөгүй.</p>
    </section>
  )
}
