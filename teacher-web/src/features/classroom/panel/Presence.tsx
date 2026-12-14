import type { PresenceStatus } from '../../../api/types'

export function presenceLabel(s: PresenceStatus): string {
  return s === 'online' ? 'Онлайн' : s === 'offline' ? 'Офлайн' : 'Онлайн төлөв мэдэгдэхгүй'
}

/** Online = togloomiin heartbeat (90 sek) - suuliin uildlees taamaglahgui. unknown = heartbeat ogt ireegui. */
export function PresenceDot({ status }: { status: PresenceStatus }) {
  return <span className={`presence-dot presence-dot--${status}`} aria-hidden />
}

export function PresenceBadge({ status }: { status: PresenceStatus }) {
  return (
    <span className={`presence-badge presence-badge--${status}`}>
      <PresenceDot status={status} />
      {status === 'unknown' ? 'Мэдээлэлгүй' : presenceLabel(status)}
    </span>
  )
}
