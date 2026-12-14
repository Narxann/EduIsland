import { useState } from 'react'
import type { ActivityItem, ClassroomStudent, StudentDetail } from '../../../api/types'
import { formatAgo, formatDate, formatDateTime, formatDuration, formatPercent, subjectName } from '../../../lib/format'
import { KnowledgeChart, SubjectBars } from './Charts'
import { PresenceBadge } from './Presence'

const TABS = ['Ерөнхий мэдээлэл', 'Ахиц', 'Алдаа ба сул тал', 'Хичээлүүд', 'Үйл ажиллагааны түүх'] as const
type Tab = (typeof TABS)[number]

interface Props {
  student: ClassroomStudent
  detail: StudentDetail | null
  loading: boolean
  error: string | null
  now: number
  onClose: () => void
}

export function StudentPanel({ student, detail, loading, error, now, onClose }: Props) {
  const [tab, setTab] = useState<Tab>('Ерөнхий мэдээлэл')
  return (
    <aside className="student-panel" aria-label="Сурагчийн дэлгэрэнгүй" onPointerDown={(e) => e.stopPropagation()}>
      <header className="student-panel__head">
        <div className="student-panel__avatar" aria-hidden>
          {(student.nickname || '?').slice(0, 1)}
        </div>
        <div className="student-panel__title">
          <h2>{student.nickname || 'Нэргүй сурагч'}</h2>
          <p>
            <span className="mono">{student.student_code}</span> · Бүртгэлийн №{student.order}
          </p>
        </div>
        <button type="button" className="icon-btn" onClick={onClose} aria-label="Хаах">
          <svg viewBox="0 0 20 20" aria-hidden><path d="M5 5l10 10M15 5L5 15" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" /></svg>
        </button>
      </header>
      <nav className="tabs" role="tablist">
        {TABS.map((t) => (
          <button key={t} role="tab" type="button" aria-selected={tab === t} className={tab === t ? 'is-active' : ''} onClick={() => setTab(t)}>
            {t}
          </button>
        ))}
      </nav>
      <div className="student-panel__body" role="tabpanel">
        {error && <div className="notice notice--error">Мэдээлэл ачаалахад алдаа гарлаа: {error}</div>}
        {!detail && !error && <div className="skeleton-list" aria-busy={loading}><span /><span /><span /></div>}
        {detail && tab === 'Ерөнхий мэдээлэл' && <Overview s={student} d={detail} now={now} />}
        {detail && tab === 'Ахиц' && <Progress d={detail} />}
        {detail && tab === 'Алдаа ба сул тал' && <Weakness d={detail} />}
        {detail && tab === 'Хичээлүүд' && <Subjects d={detail} />}
        {detail && tab === 'Үйл ажиллагааны түүх' && <Activity items={detail.activity} />}
      </div>
    </aside>
  )
}

function Stat({ label, value, hint }: { label: string; value: string; hint?: string }) {
  return (
    <div className="stat" title={hint}>
      <span className="stat__label">{label}</span>
      <span className="stat__value">{value}</span>
    </div>
  )
}

function Overview({ s, d, now }: { s: ClassroomStudent; d: StudentDetail; now: number }) {
  const o = d.overview
  const loc = o.last_location
  return (
    <div className="stack">
      <section className="card">
        <h3>Одоогийн төлөв</h3>
        <div className="row-between">
          <PresenceBadge status={d.presence.status} />
          <span className="muted small">
            {d.presence.last_heartbeat ? `Сүүлийн дохио: ${formatAgo(d.presence.last_heartbeat, now)}` : 'Тоглоомоос heartbeat ирээгүй'}
          </span>
        </div>
        {d.presence.status === 'unknown' && (
          <p className="muted small">Тоглоом идэвхтэй session-ийн дохио (heartbeat) илгээж эхлэхэд онлайн төлөв харагдана. Сүүлийн үйлдлээс таамаглахгүй.</p>
        )}
      </section>
      <section className="card">
        <h3>Өнөөдөр</h3>
        <div className="stat-grid">
          <Stat label="Идэвхтэй суралцсан" value={formatDuration(o.today_active_sec)} hint="Дасгал дээр зарцуулсан хугацаа (тоглоомын нийт хугацаа биш)" />
          <Stat label="Тусламж хүссэн" value={String(o.help_requests_today)} />
        </div>
      </section>
      <section className="card">
        <h3>Сурлагын тойм</h3>
        <div className="stat-grid">
          <Stat label="Мэдлэгийн оноо" value={String(o.knowledge_score)} hint="Тоглоомын дүрмээр: эхний оролдлогоор зөв 10, дараа нь 5, зөвлөмж авсан бол 3" />
          <Stat label="Эхний оролдлогоор зөв" value={formatPercent(o.first_try_acc)} />
          <Stat label="Хийсэн дасгал" value={String(o.attempts)} />
          <Stat label="Нийт суралцсан" value={formatDuration(o.total_active_sec)} />
          <Stat label="Дасгал хийсэн өрөө" value={s.progress.rooms_total ? `${s.progress.rooms_practiced}/${s.progress.rooms_total}` : '—'} />
          <Stat label="Сүүлийн байршил" value={loc?.subject ? `${subjectName(loc.subject)} ${loc.chapter}.${loc.room}` : '—'} />
        </div>
      </section>
      <section className="card">
        <h3>Бүртгэл</h3>
        <dl className="kv">
          <dt>Анги</dt>
          <dd>Тоглоомын нэр ба ангийн кодоор бүртгэгдсэн (жинхэнэ нэр хадгалдаггүй)</dd>
          <dt>Бүртгүүлсэн</dt>
          <dd>{d.joined_at ? formatDateTime(d.joined_at) : '—'}</dd>
          <dt>Анхны дасгал</dt>
          <dd>{o.first_activity_ts ? formatDateTime(o.first_activity_ts) : 'Дасгал хийгээгүй'}</dd>
          <dt>Сүүлийн үйлдэл</dt>
          <dd>{o.last_activity_ts ? `${formatDateTime(o.last_activity_ts)} (${formatAgo(o.last_activity_ts, now)})` : '—'}</dd>
        </dl>
      </section>
    </div>
  )
}

function Progress({ d }: { d: StudentDetail }) {
  return (
    <div className="stack">
      <section className="card">
        <h3>Мэдлэгийн оноо (хуримтлагдсан)</h3>
        {d.knowledge_series.length ? <KnowledgeChart series={d.knowledge_series} /> : <Empty text="Синк хийгдсэн дасгал алга." />}
      </section>
      <section className="card">
        <h3>Хичээлээр: дасгал хийсэн өрөө</h3>
        {d.subjects.length ? <SubjectBars subjects={d.subjects} /> : <Empty text="Хичээлийн бүтэц (islands.json) серверт олдсонгүй." />}
      </section>
      <p className="muted small">Өдөр/долоо хоног/сарын шүүлтүүр 2-р шатанд нэмэгдэнэ.</p>
    </div>
  )
}

function Weakness({ d }: { d: StudentDetail }) {
  const [open, setOpen] = useState<string | null>(null)
  return (
    <div className="stack">
      {!d.wrong_answer_detail_available && (
        <div className="notice">
          Тоглоом одоогоор зөвхөн зөв хариулсны дараа оролдлогын тоо, зөвлөмжийг илгээдэг. Сурагчийн буруу хариултын текст серверт ирдэггүй тул энд
          харуулах боломжгүй.
        </div>
      )}
      {d.weak_skills.length === 0 ? (
        <Empty text="Эхний оролдлогоор зөв хариулсан хувь 60%-иас доош сэдэв алга (хамгийн багадаа 2 дасгал)." />
      ) : (
        d.weak_skills.map((w) => (
          <section key={w.skill_id} className="card">
            <button type="button" className="row-between expander" onClick={() => setOpen(open === w.skill_id ? null : w.skill_id)} aria-expanded={open === w.skill_id}>
              <span>
                <strong>{subjectName(w.subject)} · Сэдэв {w.skill_id}</strong>
                <span className="muted small block">
                  {w.n} дасгал · эхний оролдлогоор зөв {formatPercent(w.first_try_acc)} · нэмэлт оролдлого {w.extra_attempts} · зөвлөмж {w.hints}
                </span>
              </span>
              <span className="chev" aria-hidden>{open === w.skill_id ? '−' : '+'}</span>
            </button>
            {open === w.skill_id && (
              <table className="table">
                <thead>
                  <tr><th>Асуулт</th><th>Оролдлого</th><th>Зөвлөмж</th><th>Огноо</th></tr>
                </thead>
                <tbody>
                  {w.items.map((it, i) => (
                    <tr key={i}>
                      <td className="mono">{it.qid ?? '—'}</td>
                      <td>{it.attempts}</td>
                      <td>{it.hints_used}</td>
                      <td>{formatDate(it.ts)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </section>
        ))
      )}
    </div>
  )
}

function Subjects({ d }: { d: StudentDetail }) {
  const [open, setOpen] = useState<string | null>(d.subjects[0]?.subject ?? null)
  if (!d.subjects.length) return <Empty text="Хичээлийн бүтэц серверт олдсонгүй." />
  return (
    <div className="stack">
      <div className="subject-cards">
        {d.subjects.map((s) => (
          <button key={s.subject} type="button" className={`subject-card${open === s.subject ? ' is-active' : ''}`} onClick={() => setOpen(s.subject)}>
            <span className="subject-card__name">{s.name}</span>
            <span className="subject-card__num">{s.rooms_practiced}/{s.rooms_total}</span>
            <span className="muted small">өрөө · {s.knowledge} оноо</span>
          </button>
        ))}
      </div>
      {d.subjects
        .filter((s) => s.subject === open)
        .map((s) =>
          s.chapters.map((ch) => (
            <section key={ch.chapter} className="card">
              <h3>{ch.chapter}-р бүлэг · {ch.name}</h3>
              <table className="table">
                <thead>
                  <tr><th>Дасгал</th><th>Төлөв</th><th>Эхний оролдлогоор</th><th>Оноо</th><th>Сүүлд</th></tr>
                </thead>
                <tbody>
                  {ch.rooms.map((r) => (
                    <tr key={r.room}>
                      <td>{ch.chapter}.{r.room}</td>
                      <td>{r.practiced ? <span className="tag tag--ok">Хийсэн</span> : <span className="tag">Эхлээгүй</span>}</td>
                      <td>{r.practiced ? formatPercent(r.first_try_acc) : '—'}</td>
                      <td>{r.knowledge ?? '—'}</td>
                      <td>{r.last_ts ? formatDate(r.last_ts) : '—'}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </section>
          )),
        )}
    </div>
  )
}

const ACTIVITY_TEXT: Record<ActivityItem['type'], string> = {
  exercise_completed: 'Дасгал гүйцэтгэсэн',
  teacher_help_requested: 'Багшаас тусламж хүссэн',
}

function Activity({ items }: { items: ActivityItem[] }) {
  if (!items.length) return <Empty text="Синк хийгдсэн үйл ажиллагаа алга." />
  return (
    <div className="stack">
      <p className="muted small">
        Тоглоомоос ирдэг суралцахуйн үйлдлүүд. Хичээл эхэлсэн, түвшин/тест дууссан гэсэн event тоглоомоос хараахан илгээгддэггүй. Game Points ба
        гоёлын үйлдлийг энд оруулдаггүй.
      </p>
      <ol className="timeline">
        {items.map((a, i) => (
          <li key={i} className={`timeline__item timeline__item--${a.type}`}>
            <span className="timeline__time">{formatDateTime(a.ts)}</span>
            <span className="timeline__text">
              <strong>{ACTIVITY_TEXT[a.type]}</strong>
              <span className="muted small block">
                {subjectName(a.subject)}
                {a.chapter != null ? ` ${a.chapter}.${a.room ?? ''}` : ''}
                {a.type === 'exercise_completed' && a.attempts != null ? ` · ${a.attempts} оролдлого` : ''}
                {a.hints_used ? ` · ${a.hints_used} зөвлөмж` : ''}
              </span>
            </span>
          </li>
        ))}
      </ol>
    </div>
  )
}

function Empty({ text }: { text: string }) {
  return <div className="empty">{text}</div>
}
