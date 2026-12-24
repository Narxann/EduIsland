import type { ClassroomResponse } from '../../../api/types'
import { formatClock, formatDateTime } from '../../../lib/format'

function formatDeadline(ts: number) {
  return `хугацаа ${formatDateTime(ts)}`
}
import type { SyncState } from '../useClassroom'

interface Props {
  data: ClassroomResponse | null
  sync: SyncState
  lastSuccess: number | null
  error: string | null
  onRefresh: () => void
}

function Card({ title, value, sub, muted = false }: { title: string; value: string; sub: string; muted?: boolean }) {
  return (
    <div className={`board-card${muted ? ' is-unavailable' : ''}`}>
      <span className="board-card__title">{title}</span>
      <span className="board-card__value">{value}</span>
      <span className="board-card__sub">{sub}</span>
    </div>
  )
}

/** Angiin sambar: 4 tusdaa kart + sinkiin tuluv. Hicheel tus burin uzuulelt Dashboard-d. */
export function BoardCards({ data, sync, lastSuccess, error, onRefresh }: Props) {
  const b = data?.board
  const ta = b?.today_assignment
  const ac = b?.assignment_completion
  return (
    <div className="board" role="region" aria-label="Ангийн самбар">
      {ta && ta.available ? (
        <Card
          title="Өнөөдрийн даалгавар"
          value={ta.count ? String(ta.count) : '0'}
          sub={ta.title ? `${ta.title}${ta.deadline ? ` · ${formatDeadline(ta.deadline)}` : ''}` : 'Идэвхтэй даалгавар алга'}
          muted={!ta.count}
        />
      ) : (
        <Card title="Өнөөдрийн даалгавар" value="—" sub={b ? 'Даалгаврын систем холбогдоогүй' : 'Ачаалж байна…'} muted />
      )}
      {ac && ac.available ? (
        <Card
          title="Даалгавар гүйцэтгэсэн хувь"
          value={ac.value == null ? '—' : `${Math.round(ac.value * 100)}%`}
          sub={ac.total ? `${ac.done}/${ac.total} гүйцэтгэл (идэвхтэй даалгавар)` : 'Идэвхтэй даалгавар алга'}
          muted={ac.value == null}
        />
      ) : (
        <Card title="Даалгавар гүйцэтгэсэн хувь" value="—" sub={b ? 'Даалгаврын систем холбогдоогүй' : 'Ачаалж байна…'} muted />
      )}
      <Card
        title="Ангийн дундаж мэдлэгийн оноо"
        value={b?.class_avg_knowledge == null ? '—' : String(b.class_avg_knowledge)}
        sub={b ? `${b.student_count} сурагчийн дундаж` : 'Ачаалж байна…'}
      />
      <Card
        title="Идэвхтэй сурагчдын тоо"
        value={b?.active_students == null ? '—' : `${b.active_students}/${b.student_count}`}
        sub={b && b.active_students == null ? 'Одоогоор тоглоомд онлайн сурагч алга' : 'Одоо тоглоомд онлайн'}
        muted={b != null && b.active_students == null}
      />
      <div className={`sync sync--${sync}`} role="status" aria-live="polite">
        <span className="sync__dot" aria-hidden />
        <span className="sync__text">
          <strong>
            {sync === 'ok' && 'Синк хэвийн'}
            {sync === 'loading' && 'Синк хийж байна…'}
            {sync === 'delayed' && 'Синк саатаж байна'}
            {sync === 'error' && 'Синк амжилтгүй'}
          </strong>
          <span>
            {lastSuccess ? `Сүүлд: ${formatClock(lastSuccess / 1000)}` : error ? error : 'Анхны ачаалт'}
          </span>
        </span>
        <button type="button" className="icon-btn icon-btn--sm" onClick={onRefresh} aria-label="Одоо шинэчлэх" title="Одоо шинэчлэх">
          <svg viewBox="0 0 20 20" aria-hidden><path d="M16 10a6 6 0 11-1.8-4.3M16 3.5v3.2h-3.2" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round" /></svg>
        </button>
      </div>
    </div>
  )
}
