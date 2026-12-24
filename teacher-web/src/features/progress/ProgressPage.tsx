// "Suragchiin ahits" huudas: angiin suragchdyn jagsaalt (erembeleh, haih) -> neg suragchiin 5 tab-tai delgerengui.
// Virtual angiin panel-tai ijil StudentTabs component ashiglana.
import { useMemo, useState } from 'react'
import type { ClassroomStudent, Period } from '../../api/types'
import { formatAgo, formatDuration } from '../../lib/format'
import { PresenceBadge } from '../classroom/panel/Presence'
import { StudentHeader, StudentTabs, type Tab } from '../classroom/panel/StudentPanel'
import { useClassroom, useStudentDetail, type DataSource } from '../classroom/useClassroom'

type SortKey = 'order' | 'nickname' | 'knowledge_score' | 'today_active_sec' | 'rooms' | 'last_event_ts'

const COLS: { key: SortKey; label: string; num?: boolean }[] = [
  { key: 'order', label: '№', num: true },
  { key: 'nickname', label: 'Сурагч' },
  { key: 'knowledge_score', label: 'Мэдлэгийн оноо', num: true },
  { key: 'today_active_sec', label: 'Өнөөдөр', num: true },
  { key: 'rooms', label: 'Өрөө', num: true },
  { key: 'last_event_ts', label: 'Сүүлийн үйлдэл', num: true },
]

function sortVal(s: ClassroomStudent, k: SortKey): number | string {
  if (k === 'rooms') return s.progress.rooms_practiced
  if (k === 'last_event_ts') return s.last_event_ts ?? 0
  if (k === 'nickname') return s.nickname.toLocaleLowerCase('mn')
  return s[k]
}

export function ProgressPage({ source }: { source: DataSource }) {
  const { data, error, refresh } = useClassroom(source)
  const [q, setQ] = useState('')
  const [sort, setSort] = useState<{ key: SortKey; dir: 1 | -1 }>({ key: 'order', dir: 1 })
  const [code, setCode] = useState<string | null>(null)
  const [period, setPeriod] = useState<Period>('week')
  const [tab, setTab] = useState<Tab>('Ахиц')
  const { detail, stale, loading, error: dErr } = useStudentDetail(source, code, data, period)
  const now = Date.now() / 1000

  const rows = useMemo(() => {
    const list = (data?.students ?? []).filter((s) => s.nickname.toLocaleLowerCase('mn').includes(q.trim().toLocaleLowerCase('mn')))
    return [...list].sort((a, b) => {
      const x = sortVal(a, sort.key), y = sortVal(b, sort.key)
      return (x < y ? -1 : x > y ? 1 : 0) * sort.dir
    })
  }, [data, q, sort])

  const student = data?.students.find((s) => s.student_code === code) ?? null

  if (student) {
    return (
      <div className="page page--wide">
        <button type="button" className="btn btn--ghost back" onClick={() => setCode(null)}>← Бүх сурагч</button>
        <div className="detail-page card card--flush">
          <StudentHeader student={student} />
          <StudentTabs student={student} detail={detail} stale={stale} loading={loading} error={dErr} now={now} period={period} onPeriod={setPeriod} tab={tab} onTab={setTab} />
        </div>
      </div>
    )
  }

  // togloomoos ogt dohio ireegvi bol (bvgd 'Мэдээлэлгүй') baganyg nuuna
  const showOnline = !!data && data.students.some((x) => x.presence.status !== 'unknown')
  return (
    <div className="page page--wide">
      <header className="page__head">
        <h1>Сурагчийн ахиц</h1>
        {data && <span className="muted">{data.class.name} анги · {data.students.length} сурагч</span>}
      </header>
      {error && !data && (
        <div className="notice notice--error">
          {error} <button type="button" className="btn btn--ghost" onClick={refresh}>Дахин оролдох</button>
        </div>
      )}
      <div className="toolbar-row">
        <input className="search" type="search" placeholder="Нэрээр хайх" value={q} onChange={(e) => setQ(e.target.value)} aria-label="Сурагч хайх" />
      </div>
      <div className="card card--flush">
        <table className="table table--list">
          <thead>
            <tr>
              {COLS.map((c) => (
                <th key={c.key} aria-sort={sort.key === c.key ? (sort.dir === 1 ? 'ascending' : 'descending') : 'none'}>
                  <button type="button" className="th-btn" onClick={() => setSort((s) => ({ key: c.key, dir: s.key === c.key ? ((-s.dir) as 1 | -1) : c.num ? -1 : 1 }))}>
                    {c.label}
                    {sort.key === c.key && <span aria-hidden>{sort.dir === 1 ? ' ↑' : ' ↓'}</span>}
                  </button>
                </th>
              ))}
              {showOnline && <th>Онлайн</th>}
            </tr>
          </thead>
          <tbody>
            {!data && <tr><td colSpan={7} className="muted">Ачаалж байна…</td></tr>}
            {data && rows.length === 0 && <tr><td colSpan={7} className="muted">Сурагч олдсонгүй.</td></tr>}
            {rows.map((s) => (
              <tr key={s.student_code} className="row-link" tabIndex={0} onClick={() => setCode(s.student_code)} onKeyDown={(e) => e.key === 'Enter' && setCode(s.student_code)}>
                <td>{s.order}</td>
                <td>
                  <strong>{s.nickname || 'Нэргүй'}</strong>
                  {s.open_help_requests > 0 && <span className="tag tag--warn tag--inline">тусламж</span>}
                </td>
                <td>{s.knowledge_score}</td>
                <td>{formatDuration(s.today_active_sec)}</td>
                <td>
                  <span className="mini-bar"><span style={{ width: `${s.progress.rooms_total ? (s.progress.rooms_practiced / s.progress.rooms_total) * 100 : 0}%` }} /></span>
                  {s.progress.rooms_total ? `${s.progress.rooms_practiced}/${s.progress.rooms_total}` : '—'}
                </td>
                <td>{s.last_event_ts ? formatAgo(s.last_event_ts, now) : '—'}</td>
                {showOnline && <td><PresenceBadge status={s.presence.status} /></td>}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  )
}
