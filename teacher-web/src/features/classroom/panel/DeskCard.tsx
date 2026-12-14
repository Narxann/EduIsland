import type { ClassroomStudent } from '../../../api/types'
import { formatDuration } from '../../../lib/format'
import type { Lod } from '../scene/CameraRig'
import { PresenceDot, presenceLabel } from './Presence'

interface Props {
  student: ClassroomStudent
  selected: boolean
  focused: boolean
  lod: Lod
  onClick: () => void
  onHover: (v: boolean) => void
}

/** Shiree deerh medeelliin kart. Zoom-oos hamaarch 3 tuvshin (full / compact / mini). */
export function DeskCard({ student: s, selected, focused, lod, onClick, onHover }: Props) {
  const total = s.progress.rooms_total
  const pct = total ? Math.min(1, s.progress.rooms_practiced / total) : null
  const cls = `desk-card desk-card--${lod}${selected ? ' is-selected' : ''}${focused ? ' is-focused' : ''}`
  return (
    <button
      type="button"
      className={cls}
      onClick={(e) => {
        e.stopPropagation()
        onClick()
      }}
      onPointerEnter={() => onHover(true)}
      onPointerLeave={() => onHover(false)}
      title={lod === 'dot' ? s.nickname || 'Нэргүй' : undefined}
      aria-pressed={selected}
      aria-label={`${s.nickname || 'Нэргүй сурагч'}, ${presenceLabel(s.presence.status)}`}
    >
      <span className="desk-card__head">
        <PresenceDot status={s.presence.status} />
        {lod !== 'dot' && <span className="desk-card__name">{s.nickname || 'Нэргүй'}</span>}
        {s.open_help_requests > 0 && <span className="desk-card__help" title="Өнөөдөр тусламж хүссэн">?</span>}
      </span>
      {(lod === 'full' || lod === 'compact') && (
        <span className="desk-card__stats">
          <span title="Мэдлэгийн оноо">
            <svg viewBox="0 0 16 16" aria-hidden><path d="M8 1.5l1.9 4 4.4.5-3.3 3 .9 4.3L8 11.1 4.1 13.3l.9-4.3-3.3-3 4.4-.5z" /></svg>
            {s.knowledge_score}
          </span>
          {lod === 'full' && (
            <span title="Өнөөдрийн идэвхтэй суралцсан хугацаа">
              <svg viewBox="0 0 16 16" aria-hidden><path d="M8 1.5a6.5 6.5 0 110 13 6.5 6.5 0 010-13zm0 2.2v4.6l3 1.8" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" /></svg>
              {formatDuration(s.today_active_sec)}
            </span>
          )}
        </span>
      )}
      {(lod === 'full' || lod === 'compact') && (
        <span className="desk-card__progress" title={total ? `Дасгал хийсэн өрөө: ${s.progress.rooms_practiced}/${total}` : 'Хичээлийн бүтэц олдсонгүй'}>
          <span className="bar"><span style={{ width: pct == null ? 0 : `${pct * 100}%` }} /></span>
          {lod === 'full' && <span className="lbl">{total ? `${s.progress.rooms_practiced}/${total}` : '—'}</span>}
        </span>
      )}
    </button>
  )
}
