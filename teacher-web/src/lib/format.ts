// Mongol helnii format: hugatsaa, ognoo, too.

export function formatDuration(sec: number): string {
  const s = Math.max(0, Math.round(sec))
  if (s < 60) return s === 0 ? '0 мин' : '< 1 мин'
  const m = Math.floor(s / 60)
  if (m < 60) return `${m} мин`
  const h = Math.floor(m / 60)
  const r = m % 60
  return r ? `${h} ц ${r} мин` : `${h} ц`
}

const pad = (n: number) => String(n).padStart(2, '0')

export function formatClock(ts: number): string {
  const d = new Date(ts * 1000)
  return `${pad(d.getHours())}:${pad(d.getMinutes())}`
}

export function formatDate(ts: number): string {
  const d = new Date(ts * 1000)
  return `${d.getFullYear()}.${pad(d.getMonth() + 1)}.${pad(d.getDate())}`
}

export function formatDateTime(ts: number): string {
  return `${formatDate(ts)} ${formatClock(ts)}`
}

export function formatAgo(ts: number, now: number): string {
  const d = Math.max(0, now - ts)
  if (d < 60) return 'саяхан'
  if (d < 3600) return `${Math.floor(d / 60)} минутын өмнө`
  if (d < 86400) return `${Math.floor(d / 3600)} цагийн өмнө`
  return `${Math.floor(d / 86400)} өдрийн өмнө`
}

export function formatPercent(v: number | null | undefined): string {
  return v == null ? '—' : `${Math.round(v * 100)}%`
}

export const SUBJECT_NAME: Record<string, string> = { physics: 'Физик', math: 'Математик' }

export function subjectName(s: string | null | undefined): string {
  return s ? SUBJECT_NAME[s] ?? s : '—'
}
