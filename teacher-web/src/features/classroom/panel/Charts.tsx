// Engiin SVG chart (nemelt san hereggui). Utga: backend-ees irsen bodit too.
import type { SubjectStat } from '../../../api/types'

interface Point {
  label: string
  gained: number
  total: number
}

/** Shugam = niit onoo (hurimtlagdsan), bagana = tuhain bucket-d nemsen onoo. */
export function KnowledgeChart({ series }: { series: Point[] }) {
  const W = 380, H = 170, P = { l: 34, r: 34, t: 10, b: 24 }
  const n = series.length
  const maxT = Math.max(10, ...series.map((s) => s.total))
  const minT = Math.min(...series.map((s) => s.total), maxT)
  const lo = minT === maxT ? 0 : Math.max(0, minT - (maxT - minT) * 0.15)
  const maxG = Math.max(5, ...series.map((s) => s.gained))
  const cw = (W - P.l - P.r) / Math.max(n, 1)
  const x = (i: number) => P.l + cw * (i + 0.5)
  const yT = (v: number) => H - P.b - ((v - lo) / (maxT - lo || 1)) * (H - P.t - P.b)
  const yG = (v: number) => H - P.b - (v / maxG) * (H - P.t - P.b) * 0.6
  const pts = series.map((s, i) => `${x(i)},${yT(s.total)}`).join(' ')
  const every = Math.ceil(n / 6)
  return (
    <svg className="chart" viewBox={`0 0 ${W} ${H}`} role="img" aria-label="Мэдлэгийн онооны өсөлт">
      {[lo, (lo + maxT) / 2, maxT].map((t) => (
        <g key={t}>
          <line x1={P.l} x2={W - P.r} y1={yT(t)} y2={yT(t)} className="chart__grid" />
          <text x={P.l - 6} y={yT(t)} className="chart__tick" textAnchor="end" dominantBaseline="middle">{Math.round(t)}</text>
        </g>
      ))}
      <text x={W - P.r + 6} y={yG(maxG)} className="chart__tick chart__tick--bar" dominantBaseline="middle">+{maxG}</text>
      {series.map((s, i) =>
        s.gained > 0 ? (
          <rect key={`b${i}`} x={x(i) - Math.min(cw * 0.32, 7)} width={Math.min(cw * 0.64, 14)} y={yG(s.gained)} height={H - P.b - yG(s.gained)} className="chart__bar" rx={1.5}>
            <title>{`${s.label}: +${s.gained}`}</title>
          </rect>
        ) : null,
      )}
      {n > 1 && <polyline points={pts} className="chart__line" />}
      {series.map((s, i) => (
        <circle key={i} cx={x(i)} cy={yT(s.total)} r={n > 31 ? 1.6 : 2.6} className="chart__dot">
          <title>{`${s.label}: ${s.total}`}</title>
        </circle>
      ))}
      {series.map((s, i) =>
        i % every === 0 || i === n - 1 ? (
          <text key={`l${i}`} x={x(i)} y={H - 6} className="chart__tick" textAnchor="middle">{s.label}</text>
        ) : null,
      )}
    </svg>
  )
}

/** Hicheel bureer: songoson hugatsaand nemsen onoo, uruunii ahits. */
export function SubjectBars({ subjects }: { subjects: SubjectStat[] }) {
  const maxK = Math.max(1, ...subjects.map((s) => s.knowledge_in_period))
  return (
    <div className="subject-bars">
      {subjects.map((s) => (
        <div key={s.subject} className="subject-bars__item">
          <div className="row-between">
            <strong>{s.name}</strong>
            <span className="muted small">{s.attempts_in_period} дасгал</span>
          </div>
          <div className="bars__row">
            <span className="bars__label small">Нэмсэн оноо</span>
            <span className="bars__track bars__track--brass"><span style={{ width: `${(s.knowledge_in_period / maxK) * 100}%` }} /></span>
            <span className="bars__value">+{s.knowledge_in_period}</span>
          </div>
          <div className="bars__row">
            <span className="bars__label small">Өрөө</span>
            <span className="bars__track"><span style={{ width: `${s.rooms_total ? (s.rooms_practiced / s.rooms_total) * 100 : 0}%` }} /></span>
            <span className="bars__value">{s.rooms_practiced}/{s.rooms_total}</span>
          </div>
        </div>
      ))}
    </div>
  )
}
