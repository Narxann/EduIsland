// Engiin SVG chart (nemelt san hereggui). Utga: backend-ees irsen bodit too.
import type { SubjectStat } from '../../../api/types'

export function KnowledgeChart({ series }: { series: { date: string; total: number }[] }) {
  const W = 360, H = 150, P = { l: 34, r: 10, t: 10, b: 24 }
  const max = Math.max(10, ...series.map((s) => s.total))
  const n = series.length
  const x = (i: number) => P.l + (n <= 1 ? (W - P.l - P.r) / 2 : (i / (n - 1)) * (W - P.l - P.r))
  const y = (v: number) => H - P.b - (v / max) * (H - P.t - P.b)
  const pts = series.map((s, i) => `${x(i)},${y(s.total)}`).join(' ')
  const area = `${x(0)},${H - P.b} ${pts} ${x(n - 1)},${H - P.b}`
  const ticks = [0, max / 2, max].map((v) => Math.round(v))
  return (
    <svg className="chart" viewBox={`0 0 ${W} ${H}`} role="img" aria-label="Мэдлэгийн онооны өсөлт">
      {ticks.map((t) => (
        <g key={t}>
          <line x1={P.l} x2={W - P.r} y1={y(t)} y2={y(t)} className="chart__grid" />
          <text x={P.l - 6} y={y(t)} className="chart__tick" textAnchor="end" dominantBaseline="middle">{t}</text>
        </g>
      ))}
      <polygon points={area} className="chart__area" />
      <polyline points={pts} className="chart__line" />
      {series.map((s, i) => (
        <circle key={s.date} cx={x(i)} cy={y(s.total)} r={2.6} className="chart__dot">
          <title>{`${s.date}: ${s.total}`}</title>
        </circle>
      ))}
      <text x={x(0)} y={H - 6} className="chart__tick" textAnchor="start">{series[0]?.date.slice(5)}</text>
      {n > 1 && <text x={x(n - 1)} y={H - 6} className="chart__tick" textAnchor="end">{series[n - 1]?.date.slice(5)}</text>}
    </svg>
  )
}

export function SubjectBars({ subjects }: { subjects: SubjectStat[] }) {
  return (
    <div className="bars">
      {subjects.map((s) => {
        const pct = s.rooms_total ? s.rooms_practiced / s.rooms_total : 0
        return (
          <div key={s.subject} className="bars__row">
            <span className="bars__label">{s.name}</span>
            <span className="bars__track"><span style={{ width: `${pct * 100}%` }} /></span>
            <span className="bars__value">{s.rooms_practiced}/{s.rooms_total}</span>
          </div>
        )
      })}
    </div>
  )
}
