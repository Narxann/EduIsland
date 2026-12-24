// Bagshiin dashboard (Phase 4): angiin toim, idevh, hicheel, sul sedev, ersdel, daalgavar, uliraliin dun.
import { useCallback, useEffect, useState } from 'react'
import { api, type Session } from '../../api/client'
import type { Dashboard, Period, RiskCode } from '../../api/types'
import { formatDateTime, formatDuration, formatPercent, subjectName } from '../../lib/format'
import { PERIODS } from '../classroom/panel/StudentPanel'

const RISK_TEXT: Record<RiskCode, (v: number) => string> = {
  low_predicted_success: (v) => `Дараагийн дасгалыг зөв хийх магадлал бага (${Math.round(v * 100)}%)`,
  inactive: (v) => `${Math.floor(v)} хоног дасгал хийгээгүй`,
  help_requested_today: (v) => `Өнөөдөр ${v} удаа тусламж хүссэн`,
}

function Delta({ cur, prev, pct = false }: { cur: number | null; prev: number | null; pct?: boolean }) {
  if (cur == null || prev == null) return <span className="delta muted">—</span>
  const d = pct ? Math.round((cur - prev) * 100) : cur - prev
  if (d === 0) return <span className="delta muted">өмнөхтэй ижил</span>
  return <span className={`delta ${d > 0 ? 'delta--up' : 'delta--down'}`}>{d > 0 ? '▲' : '▼'} {Math.abs(d)}{pct ? ' пункт' : ''} өмнөх үеэс</span>
}

function Kpi({ title, value, children }: { title: string; value: string; children?: React.ReactNode }) {
  return (
    <div className="kpi card">
      <span className="kpi__title">{title}</span>
      <span className="kpi__value">{value}</span>
      {children}
    </div>
  )
}

export function ActivityChart({ s }: { s: Dashboard['activity_series'] }) {
  const W = 960, H = 220, P = { l: 34, r: 34, t: 12, b: 24 }
  const n = s.length
  const maxA = Math.max(4, ...s.map((x) => x.attempts))
  const maxS = Math.max(2, ...s.map((x) => x.active_students))
  const cw = (W - P.l - P.r) / Math.max(n, 1)
  const x = (i: number) => P.l + cw * (i + 0.5)
  const yA = (v: number) => H - P.b - (v / maxA) * (H - P.t - P.b)
  const yS = (v: number) => H - P.b - (v / maxS) * (H - P.t - P.b)
  const every = Math.ceil(n / 8)
  return (
    <svg className="chart" viewBox={`0 0 ${W} ${H}`} role="img" aria-label="Суралцах идэвх">
      {[0, maxA / 2, maxA].map((t) => (
        <g key={t}>
          <line x1={P.l} x2={W - P.r} y1={yA(t)} y2={yA(t)} className="chart__grid" />
          <text x={P.l - 6} y={yA(t)} className="chart__tick" textAnchor="end" dominantBaseline="middle">{Math.round(t)}</text>
        </g>
      ))}
      <text x={W - P.r + 6} y={yS(maxS)} className="chart__tick" dominantBaseline="middle">{maxS}</text>
      {s.map((b, i) => (
        <rect key={i} x={x(i) - Math.min(cw * 0.34, 12)} width={Math.min(cw * 0.68, 24)} y={yA(b.attempts)} height={H - P.b - yA(b.attempts)} className="chart__bar" rx={2}>
          <title>{`${b.label}: ${b.attempts} дасгал, ${b.active_students} сурагч`}</title>
        </rect>
      ))}
      {n > 1 && <polyline points={s.map((b, i) => `${x(i)},${yS(b.active_students)}`).join(' ')} className="chart__line" />}
      {s.map((b, i) => <circle key={`c${i}`} cx={x(i)} cy={yS(b.active_students)} r={2.4} className="chart__dot" />)}
      {s.map((b, i) => (i % every === 0 || i === n - 1 ? <text key={`l${i}`} x={x(i)} y={H - 6} className="chart__tick" textAnchor="middle">{b.label}</text> : null))}
    </svg>
  )
}

export function DashboardPage({ session }: { session: Session | null }) {
  const [period, setPeriod] = useState<Period>('week')
  const [d, setD] = useState<Dashboard | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [loading, setLoading] = useState(false)

  const load = useCallback(async () => {
    if (!session) return
    setLoading(true)
    try {
      setD(await api.dashboard(session, period))
      setError(null)
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    } finally {
      setLoading(false)
    }
  }, [session, period])
  useEffect(() => {
    void load()
  }, [load])

  if (!session) {
    return (
      <div className="page">
        <header className="page__head"><h1>Хянах самбар</h1></header>
        <div className="notice">Тест fixture горимд хянах самбар ажиллахгүй. Backend-тэй ангиар нэвтэрнэ үү.</div>
      </div>
    )
  }

  const o = d?.overview
  const pv = d?.previous
  // 'buh hugatsaa' uyed umnuh ue gej baihgui tul hariltsuulahgui
  const cmp = period !== 'all'
  const ac = d?.assignments.assignment_completion
  return (
    <div className="page page--wide dash">
      <header className="page__head">
        <h1>Хянах самбар</h1>
        {d && <span className="muted">{d.class.name} анги · {d.student_count} сурагч</span>}
        <span className="spacer" />
        <div className="segmented segmented--inline" role="radiogroup" aria-label="Хугацаа" aria-busy={loading}>
          {PERIODS.map((p) => (
            <button key={p.id} type="button" role="radio" aria-checked={period === p.id} className={period === p.id ? 'is-active' : ''} onClick={() => setPeriod(p.id)}>
              {p.label}
            </button>
          ))}
        </div>
      </header>
      {error && <div className="notice notice--error">{error}</div>}
      {!d && !error && <div className="skeleton-list"><span /><span /><span /></div>}
      {d && o && pv && (
        <>
          <div className="kpi-row">
            <Kpi title="Идэвхтэй сурагч" value={`${o.active_students}/${d.student_count}`}>
              <span className="muted small">{o.students_never_active ? `${o.students_never_active} сурагч огт дасгал хийгээгүй` : 'Бүгд дасгал хийж эхэлсэн'}</span>
            </Kpi>
            <Kpi title="Хийсэн дасгал" value={String(o.attempts)}>{cmp && <Delta cur={o.attempts} prev={pv.attempts} />}</Kpi>
            <Kpi title="Эхний оролдлогоор зөв" value={formatPercent(o.first_try_acc)}>{cmp && <Delta cur={o.first_try_acc} prev={pv.first_try_acc} pct />}</Kpi>
            <Kpi title="Нэмсэн мэдлэгийн оноо" value={`+${o.knowledge}`}>{cmp && <Delta cur={o.knowledge} prev={pv.knowledge} />}</Kpi>
            <Kpi title="Суралцсан хугацаа" value={formatDuration(o.active_sec)}>
              <span className="muted small">Зөвхөн тайлан, дүнд орохгүй</span>
            </Kpi>
          </div>

          <div className="dash-grid">
            <section className="card dash-grid__wide">
              <h3>Суралцах идэвх</h3>
              {o.attempts ? <ActivityChart s={d.activity_series} /> : <div className="empty">Энэ хугацаанд дасгал хийгдээгүй.</div>}
              <p className="muted small legend"><span className="legend__bar" /> Дасгалын тоо <span className="legend__line" /> Идэвхтэй сурагч</p>
            </section>

            <section className="card">
              <h3>Хичээлээр</h3>
              <div className="subject-bars">
                {d.subjects.map((s) => (
                  <div key={s.subject} className="subject-bars__item">
                    <div className="row-between"><strong>{s.name}</strong><span className="muted small">{s.attempts} дасгал · +{s.knowledge}</span></div>
                    <div className="bars__row">
                      <span className="bars__label small">Эхний оролдлого</span>
                      <span className="bars__track bars__track--brass"><span style={{ width: `${(s.first_try_acc ?? 0) * 100}%` }} /></span>
                      <span className="bars__value">{formatPercent(s.first_try_acc)}</span>
                    </div>
                    <div className="bars__row">
                      <span className="bars__label small">Өрөөний хамралт</span>
                      <span className="bars__track"><span style={{ width: `${(s.avg_room_coverage ?? 0) * 100}%` }} /></span>
                      <span className="bars__value">{formatPercent(s.avg_room_coverage)}</span>
                    </div>
                  </div>
                ))}
              </div>
              <p className="muted small">Өрөөний хамралт: сурагч бүр хичээлийн хэдэн хувь өрөөнд дасгал хийсний дундаж (бүх хугацаа).</p>
            </section>

            <section className="card">
              <h3>Сул сэдэв</h3>
              <p className="muted small">Эхний оролдлогоор зөв хариулсан хувь багатай сэдвүүд. 60%-аас доош бол улаанаар тэмдэглэнэ.</p>
              {d.weak_topics.length === 0 ? (
                <div className="empty">Дүгнэлт гаргахад хангалттай өгөгдөл алга (сэдэв бүрт 5+ дасгал хэрэгтэй).</div>
              ) : (
                <ul className="list">
                  {d.weak_topics.map((t) => (
                    <li key={t.skill_id} className={t.first_try_acc < 0.6 ? 'is-weak' : ''}>
                      <span>
                        <strong>{t.skill_id}</strong>
                        <span className="muted small block">{subjectName(t.subject)} · {t.attempts} дасгал · {t.students} сурагч · {t.struggling_students} нь хүндрэлтэй</span>
                      </span>
                      <span className="tag" title="Эхний оролдлогоор зөв хариулсан хувь">Эхний оролдлогоор зөв {formatPercent(t.first_try_acc)}</span>
                    </li>
                  ))}
                </ul>
              )}
            </section>

            <section className="card">
              <h3>Анхаарах сурагчид</h3>
              {d.at_risk.length === 0 ? (
                <div className="empty">Одоогоор анхаарах шаардлагатай сурагч илрээгүй.</div>
              ) : (
                <ul className="list">
                  {d.at_risk.map((r) => (
                    <li key={r.student_code}>
                      <strong>{r.nickname || r.student_code}</strong>
                      <span className="small risk-reasons">{r.reasons.map((x) => RISK_TEXT[x.code](x.value)).join(' · ')}</span>
                    </li>
                  ))}
                </ul>
              )}
              <p className="muted small">Таамаглал: {d.at_risk_model} загвар, сүүлийн 20 дасгал (10+ дасгалтай сурагчид). Энэ бол багшид өгөх дохио, дүн биш.</p>
            </section>

            <section className="card">
              <h3>Даалгавар</h3>
              <div className="stat-grid">
                <div className="stat"><span className="stat__label">Идэвхтэй даалгавар</span><span className="stat__value">{d.assignments.today_assignment.count}</span></div>
                <div className="stat"><span className="stat__label">Гүйцэтгэсэн</span><span className="stat__value">{ac?.value == null ? '—' : `${Math.round(ac.value * 100)}%`}</span></div>
              </div>
              {d.assignments.today_assignment.title && (
                <p className="small">Дараагийн: <strong>{d.assignments.today_assignment.title}</strong>{d.assignments.today_assignment.deadline ? ` · ${formatDateTime(d.assignments.today_assignment.deadline)}` : ''}</p>
              )}
              {ac && ac.total > 0 && <p className="muted small">{ac.done}/{ac.total} гүйцэтгэл</p>}
            </section>

            <GradingCard session={session} d={d} onChanged={load} />
          </div>
        </>
      )}
    </div>
  )
}

function GradingCard({ session, d, onChanged }: { session: Session; d: Dashboard; onChanged: () => void }) {
  const g = d.grading
  const [weight, setWeight] = useState(g.weight || 10)
  const [target, setTarget] = useState(g.target)
  const [confirm, setConfirm] = useState(false)
  const [checked, setChecked] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const save = async (enabled: boolean, approved: boolean) => {
    try {
      await api.setGrading(session, { enabled, weight, target, approved })
      setConfirm(false)
      setChecked(false)
      setError(null)
      onChanged()
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    }
  }

  return (
    <section className="card dash-grid__wide">
      <div className="row-between">
        <h3>Улирлын дүнд мэдлэгийн оноо</h3>
        <span className={`tag ${g.enabled ? 'tag--ok' : ''}`}>{g.enabled ? `Идэвхтэй · ${g.weight}%` : 'Унтраалттай'}</span>
      </div>
      <p className="muted small">
        Мэдлэгийн оноо улирлын дүнгийн хамгийн ихдээ {g.max_weight}% болж болно. Анхнаасаа унтраалттай, багш тодорхой баталсны дараа л тооцогдоно. Game Points болон суралцсан хугацаа дүнд огт
        орохгүй.
      </p>
      <div className="form-row">
        <label className="field field--sm">
          <span>Жин (%)</span>
          <input type="number" min={1} max={g.max_weight} value={weight} onChange={(e) => setWeight(Math.min(g.max_weight, Math.max(0, Number(e.target.value) || 0)))} />
        </label>
        <label className="field field--md">
          <span>Бүтэн жин авах оноо</span>
          <input type="number" min={1} value={target} onChange={(e) => setTarget(Math.max(1, Number(e.target.value) || 1))} />
        </label>
        {g.enabled ? (
          <>
            <button type="button" className="btn btn--ghost align-end" onClick={() => setConfirm(true)}>Өөрчлөх…</button>
            <button type="button" className="btn btn--ghost align-end" onClick={() => save(false, false)}>Унтраах</button>
          </>
        ) : (
          <button type="button" className="btn btn--primary align-end" onClick={() => setConfirm(true)} disabled={weight <= 0}>Идэвхжүүлэх…</button>
        )}
      </div>
      <p className="muted small">Тооцоо: min(1, мэдлэгийн оноо / {target}) × {weight}%. Жишээ: {Math.round(target / 2)} оноо → {(weight / 2).toFixed(1)} пункт.</p>
      {error && <div className="notice notice--error">{error}</div>}
      {g.enabled && g.rows && (
        <table className="table">
          <thead><tr><th>Сурагч</th><th>Мэдлэгийн оноо</th><th>Дүнд нэмэгдэх</th></tr></thead>
          <tbody>
            {g.rows.map((r) => (
              <tr key={r.student_code}><td>{r.nickname || r.student_code}</td><td>{r.knowledge}</td><td>{r.points} / {g.weight}</td></tr>
            ))}
          </tbody>
        </table>
      )}
      {confirm && (
        <div className="modal" role="dialog" aria-modal="true" aria-labelledby="grade-title">
          <div className="modal__box card">
            <h2 id="grade-title">Мэдлэгийн оноог дүнд оруулах</h2>
            <dl className="kv">
              <dt>Жин</dt><dd>Улирлын дүнгийн {weight}%</dd>
              <dt>Бүтэн жин</dt><dd>{target} мэдлэгийн оноо</dd>
            </dl>
            <p className="small">Мэдлэгийн оноо нь тоглоомын дасгалаас тооцогддог. Эхний оролдлогоор зөв бол 10, дараа нь зөв бол 5, зөвлөмж авсан бол 3 оноо.</p>
            <label className="check"><input type="checkbox" checked={checked} onChange={(e) => setChecked(e.target.checked)} /> Би энэ тооцоог шалгаж, дүнд оруулахыг баталж байна</label>
            <div className="form-actions">
              <button type="button" className="btn btn--ghost" onClick={() => setConfirm(false)}>Болих</button>
              <button type="button" className="btn btn--primary" disabled={!checked} onClick={() => save(true, true)}>Батлах</button>
            </div>
          </div>
        </div>
      )}
    </section>
  )
}
