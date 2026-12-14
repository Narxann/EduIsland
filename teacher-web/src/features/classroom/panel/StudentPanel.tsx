import { useMemo, useState } from 'react'
import type { ActivityItem, ActivityType, AttemptView, ClassroomStudent, Period, StudentDetail, SubjectStat } from '../../../api/types'
import { formatAgo, formatDateTime, formatDuration, formatPercent, subjectName } from '../../../lib/format'
import { KnowledgeChart, SubjectBars } from './Charts'
import { PresenceBadge } from './Presence'

export const TABS = ['Ерөнхий мэдээлэл', 'Ахиц', 'Алдаа ба сул тал', 'Хичээлүүд', 'Үйл ажиллагааны түүх'] as const
export type Tab = (typeof TABS)[number]

export const PERIODS: { id: Period; label: string }[] = [
  { id: 'day', label: 'Өдөр' },
  { id: 'week', label: '7 хоног' },
  { id: 'month', label: 'Сар' },
  { id: 'all', label: 'Бүх хугацаа' },
]

interface ViewProps {
  student: ClassroomStudent
  detail: StudentDetail | null
  stale: StudentDetail | null
  loading: boolean
  error: string | null
  now: number
  period: Period
  onPeriod: (p: Period) => void
  tab: Tab
  onTab: (t: Tab) => void
}

/** Suragchiin 5 tab: virtual angiin panel ba "Suragchiin ahits" huudsand ijil component. */
export function StudentTabs({ student, detail, stale, loading, error, now, period, onPeriod, tab, onTab }: ViewProps) {
  // period solihod hooson bolohgui: umnuh ugugdliig haruulj, achaallyg temdeglene
  const d = detail ?? (tab === 'Ахиц' ? null : stale)
  return (
    <>
      <nav className="tabs" role="tablist">
        {TABS.map((t) => (
          <button key={t} role="tab" type="button" aria-selected={tab === t} className={tab === t ? 'is-active' : ''} onClick={() => onTab(t)}>
            {t}
          </button>
        ))}
      </nav>
      <div className="student-panel__body" role="tabpanel">
        {error && <div className="notice notice--error">Мэдээлэл ачаалахад алдаа гарлаа: {error}</div>}
        {tab === 'Ахиц' && <PeriodSwitch value={period} onChange={onPeriod} busy={loading} />}
        {!d && !error && <div className="skeleton-list" aria-busy={loading}><span /><span /><span /></div>}
        {d && tab === 'Ерөнхий мэдээлэл' && <Overview s={student} d={d} now={now} />}
        {d && tab === 'Ахиц' && <Progress d={d} />}
        {d && tab === 'Алдаа ба сул тал' && <Weakness d={d} />}
        {d && tab === 'Хичээлүүд' && <Subjects d={d} now={now} />}
        {d && tab === 'Үйл ажиллагааны түүх' && <Activity items={d.activity} />}
      </div>
    </>
  )
}

interface PanelProps {
  student: ClassroomStudent
  detail: StudentDetail | null
  stale: StudentDetail | null
  loading: boolean
  error: string | null
  now: number
  period: Period
  onPeriod: (p: Period) => void
  onClose: () => void
}

export function StudentHeader({ student, onClose, closeLabel = 'Хаах' }: { student: ClassroomStudent; onClose?: () => void; closeLabel?: string }) {
  return (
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
      {onClose && (
        <button type="button" className="icon-btn" onClick={onClose} aria-label={closeLabel}>
          <svg viewBox="0 0 20 20" aria-hidden><path d="M5 5l10 10M15 5L5 15" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" /></svg>
        </button>
      )}
    </header>
  )
}

export function StudentPanel(p: PanelProps) {
  const [tab, setTab] = useState<Tab>('Ерөнхий мэдээлэл')
  return (
    <aside className="student-panel" aria-label="Сурагчийн дэлгэрэнгүй" onPointerDown={(e) => e.stopPropagation()}>
      <StudentHeader student={p.student} onClose={p.onClose} />
      <StudentTabs {...p} tab={tab} onTab={setTab} />
    </aside>
  )
}

function PeriodSwitch({ value, onChange, busy }: { value: Period; onChange: (p: Period) => void; busy: boolean }) {
  return (
    <div className="segmented" role="radiogroup" aria-label="Хугацаа" aria-busy={busy}>
      {PERIODS.map((p) => (
        <button key={p.id} type="button" role="radio" aria-checked={value === p.id} className={value === p.id ? 'is-active' : ''} onClick={() => onChange(p.id)}>
          {p.label}
        </button>
      ))}
    </div>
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

function roomName(subject: string | null, chapter: number | null, room: number | null, title?: string | null) {
  if (!subject) return '—'
  return `${subjectName(subject)} ${chapter ?? ''}.${room ?? ''}${title ? ` · ${title}` : ''}`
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
        {loc && <p className="small">Сүүлд: <strong>{roomName(loc.subject, loc.chapter, loc.room, loc.room_title)}</strong></p>}
      </section>
      <section className="card">
        <h3>Өнөөдөр</h3>
        <div className="stat-grid stat-grid--3">
          <Stat label="Идэвхтэй суралцсан" value={formatDuration(o.today_active_sec)} hint="Дасгал дээр зарцуулсан хугацаа (тоглоомын нийт хугацаа биш)" />
          <Stat label="Дасгал" value={String(o.today_attempts)} />
          <Stat label="Мэдлэгийн оноо" value={`+${o.today_knowledge}`} />
          <Stat label="Тусламж хүссэн" value={String(o.help_requests_today)} />
        </div>
      </section>
      <section className="card">
        <h3>Сурлагын тойм</h3>
        <div className="stat-grid stat-grid--3">
          <Stat label="Мэдлэгийн оноо" value={String(o.knowledge_score)} hint="Тоглоомын дүрмээр: эхний оролдлогоор зөв 10, дараа нь 5, зөвлөмж авсан бол 3" />
          <Stat label="Эхний оролдлогоор зөв" value={formatPercent(o.first_try_acc)} />
          <Stat label="Хийсэн дасгал" value={String(o.attempts)} />
          <Stat label="Дасгал хийсэн өрөө" value={s.progress.rooms_total ? `${s.progress.rooms_practiced}/${s.progress.rooms_total}` : '—'} />
          <Stat label="Дуусгасан өрөө" value={String(o.rooms_completed)} hint="Өрөөний сүүлийн асуултыг зөв хариулсан (quiz, lab3d өрөөнд л тодорхойлогдоно)" />
          <Stat label="Идэвхтэй өдөр" value={String(o.active_days)} />
          <Stat label="Нийт суралцсан" value={formatDuration(o.total_active_sec)} />
          <Stat label="Нийт тусламж" value={String(o.help_requests_total)} />
        </div>
      </section>
      <section className="card">
        <h3>Анги ба бүртгэл</h3>
        <dl className="kv">
          <dt>Тоглоомын нэр</dt>
          <dd>{d.nickname || '—'} <span className="muted small">(жинхэнэ нэр хадгалдаггүй)</span></dd>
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

const PERIOD_TEXT: Record<Period, string> = { day: 'Өнөөдөр', week: 'Сүүлийн 7 хоног', month: 'Сүүлийн 30 хоног', all: 'Бүх хугацаа' }

function Progress({ d }: { d: StudentDetail }) {
  const p = d.period_summary
  return (
    <div className="stack">
      <section className="card">
        <h3>{PERIOD_TEXT[d.period.name]}</h3>
        <div className="stat-grid stat-grid--3">
          <Stat label="Нэмсэн оноо" value={`+${p.knowledge_gained}`} />
          <Stat label="Дасгал" value={String(p.attempts)} />
          <Stat label="Эхний оролдлогоор зөв" value={formatPercent(p.first_try_acc)} />
          <Stat label="Идэвхтэй хугацаа" value={formatDuration(p.active_sec)} />
          <Stat label="Тусламж хүссэн" value={String(p.help_requests)} />
        </div>
      </section>
      <section className="card">
        <h3>Мэдлэгийн оноо — хугацаагаар</h3>
        {d.overview.attempts ? <KnowledgeChart series={d.knowledge_series} /> : <Empty text="Синк хийгдсэн дасгал алга." />}
        <p className="muted small legend">
          <span className="legend__line" /> Нийт оноо (хуримтлагдсан) <span className="legend__bar" /> {d.period.name === 'day' ? 'Цагт' : 'Өдөрт'} нэмсэн
        </p>
      </section>
      <section className="card">
        <h3>Хичээлээр</h3>
        {d.subjects.length ? <SubjectBars subjects={d.subjects} /> : <Empty text="Хичээлийн бүтэц (islands.json) серверт олдсонгүй." />}
      </section>
    </div>
  )
}

function QuestionBlock({ a, wrongAvailable }: { a: AttemptView; wrongAvailable: boolean }) {
  const q = a.question
  return (
    <div className="attempt">
      <div className="attempt__head">
        <span className={`tag ${a.first_try ? 'tag--ok' : 'tag--warn'}`}>{a.first_try ? 'Эхний оролдлогоор зөв' : `${a.attempts} оролдлогоор зөв`}</span>
        {a.hints_used > 0 && <span className="tag">{a.hints_used} зөвлөмж</span>}
        <span className="muted small">{formatDateTime(a.ts)} · {roomName(a.subject, a.chapter, a.room)}</span>
      </div>
      {q ? (
        <>
          <p className="attempt__q">{q.kind === 'lab_step' ? `Туршилтын алхам: ${q.text}` : q.text}</p>
          <dl className="kv kv--tight">
            {q.correct_answer && (
              <>
                <dt>Зөв хариулт</dt>
                <dd><strong>{q.correct_answer}</strong></dd>
              </>
            )}
            <dt>Сурагчийн хариулт</dt>
            <dd className="muted">{wrongAvailable ? '—' : a.attempts > 1 ? 'Буруу хариултууд тоглоомоос ирдэггүй' : 'Эхний оролдлогоор зөв'}</dd>
            {q.explanation && (
              <>
                <dt>Тайлбар</dt>
                <dd>{q.explanation}</dd>
              </>
            )}
          </dl>
        </>
      ) : (
        <p className="muted small">Асуултын текст контентоос олдсонгүй ({a.qid ?? 'qid алга'}).</p>
      )}
    </div>
  )
}

function Weakness({ d }: { d: StudentDetail }) {
  const [open, setOpen] = useState<string | null>(d.weak_skills[0]?.skill_id ?? null)
  const [onlyWrong, setOnlyWrong] = useState(true)
  return (
    <div className="stack">
      <section className="card">
        <h3>Сэдвүүд (эхний оролдлогоор зөв хувиар)</h3>
        {d.skills.length === 0 ? (
          <Empty text="Синк хийгдсэн дасгал алга." />
        ) : (
          <div className="bars">
            {d.skills.map((s) => (
              <div key={s.skill_id} className={`bars__row bars__row--wide${s.first_try_acc < 0.6 && s.n >= 2 ? ' is-weak' : ''}`}>
                <span className="bars__label" title={s.skill_id}>{s.skill_id}</span>
                <span className="bars__track"><span style={{ width: `${s.first_try_acc * 100}%` }} /></span>
                <span className="bars__value">{formatPercent(s.first_try_acc)}</span>
              </div>
            ))}
          </div>
        )}
        <p className="muted small">Сул сэдэв: эхний оролдлогоор зөв 60%-иас бага, хамгийн багадаа 2 дасгалтай.</p>
      </section>
      {!d.wrong_answer_detail_available && (
        <div className="notice">
          Тоглоом зөвхөн зөв хариулсны дараа оролдлогын тоо, зөвлөмжийг илгээдэг. Асуулт, зөв хариулт, тайлбарыг тоглоомын контентоос харуулна. Сурагчийн буруу
          хариултын текст серверт ирдэггүй.
        </div>
      )}
      {d.weak_skills.length === 0 ? (
        <Empty text="Сул сэдэв илрээгүй." />
      ) : (
        d.weak_skills.map((w) => {
          const items = onlyWrong ? w.items.filter((i) => !i.first_try) : w.items
          return (
            <section key={w.skill_id} className="card">
              <button type="button" className="row-between expander" onClick={() => setOpen(open === w.skill_id ? null : w.skill_id)} aria-expanded={open === w.skill_id}>
                <span>
                  <strong>{w.skill_id}</strong>
                  <span className="muted small block">
                    {subjectName(w.subject)} · {w.n} дасгал · эхний оролдлогоор зөв {formatPercent(w.first_try_acc)} · нэмэлт оролдлого {w.extra_attempts} · зөвлөмж {w.hints}
                  </span>
                </span>
                <span className="chev" aria-hidden>{open === w.skill_id ? '−' : '+'}</span>
              </button>
              {open === w.skill_id && (
                <div className="stack stack--tight">
                  <label className="check small">
                    <input type="checkbox" checked={onlyWrong} onChange={(e) => setOnlyWrong(e.target.checked)} /> Зөвхөн алдаатай оролдлого
                  </label>
                  {items.length === 0 ? <Empty text="Алдаатай оролдлого алга." /> : items.map((a, i) => <QuestionBlock key={`${a.qid}-${a.ts}-${i}`} a={a} wrongAvailable={d.wrong_answer_detail_available} />)}
                </div>
              )}
            </section>
          )
        })
      )}
    </div>
  )
}

function roomStatus(r: SubjectStat['chapters'][number]['rooms'][number]) {
  if (r.completed) return <span className="tag tag--ok">Дуусгасан</span>
  if (r.practiced) return <span className="tag tag--warn" title={r.completion_known ? '' : 'Энэ төрлийн өрөөнд дууссаныг тодорхойлох боломжгүй'}>{r.completion_known ? 'Хийж байгаа' : 'Хийсэн'}</span>
  return <span className="tag">Эхлээгүй</span>
}

function Subjects({ d, now }: { d: StudentDetail; now: number }) {
  const [open, setOpen] = useState<string | null>(null)
  if (!d.subjects.length) return <Empty text="Хичээлийн бүтэц серверт олдсонгүй." />
  const sub = d.subjects.find((s) => s.subject === open)
  return (
    <div className="stack">
      <div className="subject-cards">
        {d.subjects.map((s) => (
          <button key={s.subject} type="button" className={`subject-card${open === s.subject ? ' is-active' : ''}`} onClick={() => setOpen(open === s.subject ? null : s.subject)} aria-expanded={open === s.subject}>
            <span className="subject-card__name">{s.name}</span>
            <span className="subject-card__num">{s.rooms_practiced}/{s.rooms_total}</span>
            <span className="muted small">өрөө хийсэн · {s.rooms_completed} дуусгасан</span>
            <span className="subject-card__meta">
              <span>{s.knowledge} оноо</span>
              <span>{formatPercent(s.first_try_acc)} зөв</span>
            </span>
          </button>
        ))}
      </div>
      {!sub && <p className="muted small">Хичээлийг сонгож бүлэг, сэдэв, түвшнийг харна уу.</p>}
      {sub &&
        sub.chapters.map((ch) => (
          <section key={ch.chapter} className="card">
            <h3>{ch.chapter}-р бүлэг · {ch.name}</h3>
            <table className="table">
              <thead>
                <tr><th>Түвшин</th><th>Төлөв</th><th>Зөв</th><th>Оноо</th><th>Сүүлд</th></tr>
              </thead>
              <tbody>
                {ch.rooms.map((r) => (
                  <tr key={r.room}>
                    <td>
                      <strong>{ch.chapter}.{r.room}</strong> {r.title ?? ''}
                      {r.topic && <span className="muted small block">{r.topic}</span>}
                    </td>
                    <td>{roomStatus(r)}</td>
                    <td>{r.practiced ? formatPercent(r.first_try_acc) : '—'}</td>
                    <td>{r.knowledge ?? '—'}</td>
                    <td>{r.last_ts ? formatAgo(r.last_ts, now) : '—'}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </section>
        ))}
      {sub && (
        <section className="card">
          <h3>Сүүлийн үйл ажиллагаа · {sub.name}</h3>
          {sub.recent.length === 0 ? (
            <Empty text="Энэ хичээлд дасгал хийгээгүй." />
          ) : (
            <ul className="list">
              {sub.recent.map((a, i) => (
                <li key={i}>
                  <span>{a.question?.text ?? `${a.chapter}.${a.room} дасгал`}</span>
                  <span className="muted small">{a.attempts} оролдлого · {formatAgo(a.ts, now)}</span>
                </li>
              ))}
            </ul>
          )}
        </section>
      )}
    </div>
  )
}

const ACTIVITY_TEXT: Record<ActivityType, string> = {
  room_started: 'Шинэ өрөө (хичээл) эхэлсэн',
  exercise_completed: 'Дасгал гүйцэтгэсэн',
  room_completed: 'Өрөө (түвшин) дуусгасан',
  teacher_help_requested: 'Багшаас тусламж хүссэн',
}
const FILTERS: { id: 'all' | ActivityType; label: string }[] = [
  { id: 'all', label: 'Бүгд' },
  { id: 'exercise_completed', label: 'Дасгал' },
  { id: 'room_completed', label: 'Дуусгасан' },
  { id: 'teacher_help_requested', label: 'Тусламж' },
]

function Activity({ items }: { items: ActivityItem[] }) {
  const [f, setF] = useState<'all' | ActivityType>('all')
  const shown = useMemo(() => (f === 'all' ? items : items.filter((i) => i.type === f || (f === 'room_completed' && i.type === 'room_started'))), [items, f])
  if (!items.length) return <Empty text="Синк хийгдсэн үйл ажиллагаа алга." />
  return (
    <div className="stack">
      <div className="chips" role="radiogroup" aria-label="Шүүлтүүр">
        {FILTERS.map((x) => (
          <button key={x.id} type="button" role="radio" aria-checked={f === x.id} className={`chip${f === x.id ? ' is-active' : ''}`} onClick={() => setF(x.id)}>
            {x.label}
          </button>
        ))}
      </div>
      <ol className="timeline">
        {shown.map((a, i) => (
          <li key={i} className={`timeline__item timeline__item--${a.type}`}>
            <span className="timeline__time">{formatDateTime(a.ts)}</span>
            <span className="timeline__text">
              <strong>{ACTIVITY_TEXT[a.type]}</strong>
              <span className="muted small block">
                {roomName(a.subject, a.chapter, a.room, a.room_title)}
                {a.type === 'exercise_completed' && a.attempts != null ? ` · ${a.attempts} оролдлого` : ''}
                {a.hints_used ? ` · ${a.hints_used} зөвлөмж` : ''}
              </span>
              {a.question && <span className="small block timeline__q">{a.question}</span>}
            </span>
          </li>
        ))}
      </ol>
      <p className="muted small">
        Тест дууссан гэсэн event тоглоомд одоогоор байхгүй. "Өрөө эхэлсэн" нь тухайн өрөөнд хийсэн анхны дасгалаас, "дуусгасан" нь өрөөний сүүлийн асуултаас тодорхойлогдоно. Game
        Points ба гоёлын үйлдлийг энд оруулдаггүй.
      </p>
    </div>
  )
}

export function Empty({ text }: { text: string }) {
  return <div className="empty">{text}</div>
}
