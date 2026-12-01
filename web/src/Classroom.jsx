// Изометр ангийн өрөө: сурагч бүр ширээндээ дүрээрээ сууж, нэр болон өнөөдөр хичээллэсэн цаг нь харагдана.
// Дарахад дэлгэрэнгүй нээгдэнэ. Сул ширээ = бүртгүүлээгүй сурагч.
// Zurag: SVG, zuvhun hyalbar durs (old utas/laptop deer ch hurdan).

const TW = 64 // neg nudnii urgun (iso)
const TH = 32 // neg nudnii undur (iso)
const COLS = 5
const XS = 3.1 // shiree hoorondiin zai (baganaar)
const YS = 3.6 // shiree hoorondiin zai (egneeer)

// grid (x, y, z) -> delgetsiin tseg
const iso = (x, y, z = 0, ox = 0, oy = 0) => [ox + (x - y) * (TW / 2), oy + (x + y) * (TH / 2) - z]
const pts = (arr) => arr.map((p) => p.join(',')).join(' ')

const STATUS = { green: '#2c8a4f', yellow: '#f2b705', red: '#d94a3a' }
// Togloomiin GameState.SKINS / HAIR_COLORS-tei ijil (dur hoyor gazar adilhan haragdana)
const SKIN = ['#f1c9a5', '#e0a77a', '#c98d62', '#a86f48']
const HAIR = ['#1f1a17', '#3a2418', '#6b4226', '#c9a24a', '#9aa0a6']
const SHIRT = ['#2f6fde', '#c2378a', '#2c8a4f', '#e07a1f', '#7b52c7', '#0f8b8d']

export const fmtTime = (sec) => {
  if (!sec) return '0 мин'
  const m = Math.round(sec / 60)
  return m < 60 ? `${m} мин` : `${Math.floor(m / 60)} ц ${m % 60} мин`
}

// kod-oos togtmol ungu (neg suragch urgelj ijil durtei)
const hash = (s) => [...s].reduce((a, c) => (a * 31 + c.charCodeAt(0)) >>> 0, 7)

function Desk({ x, y, ox, oy }) {
  // shireenii deed tal (1.4 x 0.8 nud), 0.7 nud undurt
  const h = 22
  const a = iso(x, y, h, ox, oy), b = iso(x + 1.4, y, h, ox, oy), c = iso(x + 1.4, y + 0.8, h, ox, oy), d = iso(x, y + 0.8, h, ox, oy)
  const leg = (px, py) => { const [lx, ly] = iso(px, py, 0, ox, oy); return <line x1={lx} y1={ly} x2={lx} y2={ly - h} stroke="#2b2f36" strokeWidth="2" /> }
  return (
    <g>
      {leg(x + 0.1, y + 0.7)}{leg(x + 1.3, y + 0.7)}{leg(x + 1.3, y + 0.1)}
      <polygon points={pts([a, b, c, d])} fill="#c99a62" stroke="#9c6b3e" />
      <polygon points={pts([d, c, [c[0], c[1] + 5], [d[0], d[1] + 5]])} fill="#9c6b3e" />
      <polygon points={pts([c, b, [b[0], b[1] + 5], [c[0], c[1] + 5]])} fill="#b07d4f" />
      {/* nom */}
      <polygon points={pts([iso(x + 0.5, y + 0.2, h + 1, ox, oy), iso(x + 0.9, y + 0.2, h + 1, ox, oy), iso(x + 0.9, y + 0.55, h + 1, ox, oy), iso(x + 0.5, y + 0.55, h + 1, ox, oy)])} fill="#f4e7b0" />
    </g>
  )
}

function Kid({ s, cx, cy, sel, onClick }) {
  const k = hash(s.student_code)
  const ring = STATUS[s.activity] || '#8a9098'
  // togloomoos irsen dur baival tuuniig, ugui bol kod-oos togtmol ungu
  const av = s.avatar || {}
  const wear = av.wear || {}
  const skin = SKIN[(av.skin ?? k) % SKIN.length]
  const hair = HAIR[(av.hair_col ?? (k >> 3)) % HAIR.length]
  const body = wear.body === 'lab_coat' ? '#f7f7f2' : wear.body === 'deel' ? '#2f6fde' : av.shirt || SHIRT[k % SHIRT.length]
  const style = (av.hair ?? 0) % 4
  const hy = cy - 38
  return (
    <g className="kid" onClick={onClick} style={{ cursor: 'pointer' }} role="button" aria-label={`${s.nickname}, ${fmtTime(s.today_sec)}`}>
      <ellipse cx={cx} cy={cy + 2} rx="16" ry="6" fill="rgba(0,0,0,.18)" />
      {/* bie */}
      <path d={`M${cx - 14} ${cy} Q${cx - 14} ${cy - 26} ${cx} ${cy - 26} Q${cx + 14} ${cy - 26} ${cx + 14} ${cy} Z`} fill={body} stroke={wear.body === 'lab_coat' ? '#c9cdd2' : 'none'} />
      {wear.body === 'deel' && <rect x={cx - 13} y={cy - 12} width="26" height="4" fill="#f2b705" />}
      {style === 1 && <rect x={cx - 13} y={hy - 4} width="26" height="22" rx="6" fill={hair} />}
      {/* tolgoi */}
      <circle cx={cx} cy={hy} r="13" fill={skin} stroke={sel ? '#2f6fde' : ring} strokeWidth={sel ? 4 : 3} />
      <path d={`M${cx - 13} ${hy - 2} Q${cx} ${hy - 22} ${cx + 13} ${hy - 2} Q${cx} ${hy - 10} ${cx - 13} ${hy - 2}Z`} fill={hair} />
      {style === 2 && <circle cx={cx} cy={hy - 17} r="5" fill={hair} />}
      {style === 3 && [-9, -3, 3, 9].map((dx) => <circle key={dx} cx={cx + dx} cy={hy - 13} r="4.5" fill={hair} />)}
      <circle cx={cx - 4.5} cy={hy + 1} r="1.6" fill="#1d2733" /><circle cx={cx + 4.5} cy={hy + 1} r="1.6" fill="#1d2733" />
      {wear.face === 'glasses' && <path d={`M${cx - 9} ${hy} h7 M${cx + 2} ${hy} h7 M${cx - 2} ${hy} h4`} stroke="#1d2733" strokeWidth="2" />}
      {wear.face === 'goggles' && <rect x={cx - 10} y={hy - 3} width="20" height="6" rx="3" fill="#5df2ff" />}
      {wear.hat === 'cap' && <path d={`M${cx - 12} ${hy - 8} Q${cx} ${hy - 22} ${cx + 12} ${hy - 8} Z M${cx} ${hy - 9} h14 v3 h-14Z`} fill="#d94a3a" />}
      {wear.hat === 'mongol_hat' && <g><path d={`M${cx - 12} ${hy - 9} L${cx} ${hy - 26} L${cx + 12} ${hy - 9} Z`} fill="#2f6fde" /><rect x={cx - 13} y={hy - 11} width="26" height="4" rx="2" fill="#3a2418" /><circle cx={cx} cy={hy - 27} r="2.5" fill="#d94a3a" /></g>}
      {wear.hat === 'headphones' && <path d={`M${cx - 14} ${hy + 2} Q${cx} ${hy - 26} ${cx + 14} ${hy + 2}`} stroke="#2b2f36" strokeWidth="3" fill="none" />}
      {/* ner + unuudriin tsag neg pill dotor */}
      <g transform={`translate(${cx}, ${cy + 22})`}>
        <rect x="-40" y="-13" width="80" height="34" rx="12" fill={sel ? '#1d2733' : '#fff'} stroke={ring} strokeWidth="2" />
        <text textAnchor="middle" y="1" fontSize="12" fontWeight="900" fill={sel ? '#fff' : '#1d2733'}>{s.nickname.slice(0, 10)}</text>
        <text textAnchor="middle" y="15" fontSize="10.5" fontWeight="800" fill={sel ? '#ffe28a' : '#1f4fa8'}>{fmtTime(s.today_sec)}</text>
      </g>
      {(s.help_requests.length > 0 || s.at_risk) && (
        <g transform={`translate(${cx + 16}, ${cy - 54})`}>
          <circle r="10" fill={s.help_requests.length ? '#f2b705' : '#d94a3a'} stroke="#fff" strokeWidth="2" />
          <text textAnchor="middle" y="4" fontSize="12" fontWeight="900" fill="#fff">!</text>
        </g>
      )}
    </g>
  )
}

export default function Classroom({ data, sel, onSelect }) {
  const st = data.students
  const n = Math.max(data.class.student_count || 0, st.length)
  const rows = Math.ceil(n / COLS)
  // undur: hana, samvar, shireenuud
  const W = COLS * XS + 0.8
  const D = rows * YS + 3.2
  const ox = D * (TW / 2) + 40
  const oy = 150
  const wallH = 150
  const width = (W + D) * (TW / 2) + 80
  const height = oy + (W + D) * (TH / 2) + 90

  const f = (x, y, z = 0) => iso(x, y, z, ox, oy)
  const floor = [f(0, 0), f(W, 0), f(W, D), f(0, D)]
  const leftWall = [f(0, 0), f(0, D), f(0, D, wallH), f(0, 0, wallH)]
  const backWall = [f(0, 0), f(W, 0), f(W, 0, wallH), f(0, 0, wallH)]
  const board = [f(W * 0.3, 0, 110), f(W * 0.72, 0, 110), f(W * 0.72, 0, 50), f(W * 0.3, 0, 50)]
  const [bx, by] = f(W * 0.51, 0, 84)
  const now = new Date()
  const hhmm = `${String(now.getHours()).padStart(2, '0')}:${String(now.getMinutes()).padStart(2, '0')}`

  const seats = Array.from({ length: n }, (_, i) => ({ s: st[i] || null, x: 0.8 + (i % COLS) * XS, y: 3.2 + Math.floor(i / COLS) * YS }))

  return (
    <svg viewBox={`0 0 ${width} ${height}`} className="classroom" role="img" aria-label="Виртуал анги">
      <defs>
        <pattern id="planks" width="24" height="12" patternUnits="userSpaceOnUse">
          <rect width="24" height="12" fill="#e8c99a" /><rect y="11" width="24" height="1" fill="#c9a06c" />
        </pattern>
      </defs>
      <polygon points={pts(floor)} fill="url(#planks)" stroke="#b9925e" />
      <polygon points={pts(leftWall)} fill="#7f97b8" />
      <polygon points={pts(backWall)} fill="#c94f3f" />
      {/* tsonh (zuun hana) */}
      {[0.25, 0.55].map((t) => {
        const y0 = D * t
        return <polygon key={t} points={pts([f(0, y0, 120), f(0, y0 + D * 0.18, 120), f(0, y0 + D * 0.18, 60), f(0, y0, 60)])} fill="#ffe7b0" stroke="#f4f1e6" strokeWidth="4" />
      })}
      {/* samvar */}
      <polygon points={pts(board)} fill="#2f5a46" stroke="#8a6a48" strokeWidth="6" />
      <text x={bx} y={by - 8} textAnchor="middle" fontSize="13" fontWeight="900" fill="#f4f1e6">{data.class.name} анги</text>
      <text x={bx} y={by + 14} textAnchor="middle" fontSize="22" fontWeight="900" fill="#ffe28a">{hhmm}</text>
      {/* bagshiin shiree */}
      <Desk x={W - 3.4} y={1.1} ox={ox} oy={oy} />
      {/* shiree + suragch: hol baigaagaas oir ruu (x+y) eremblej zurna, tegeheer davhardal zuv bolno */}
      {[...seats].sort((a, b) => a.x + a.y - (b.x + b.y)).map((p, i) => {
        const [cx, cy] = f(p.x + 0.7, p.y + 1.3)
        return (
          <g key={'s' + i}>
            <Desk x={p.x} y={p.y} ox={ox} oy={oy} />
            {p.s
              ? <Kid s={p.s} cx={cx} cy={cy} sel={sel?.student_code === p.s.student_code} onClick={() => onSelect(p.s)} />
              : <text x={cx} y={cy + 8} textAnchor="middle" fontSize="11" fontWeight="800" fill="#8a7a62">сул</text>}
          </g>
        )
      })}
    </svg>
  )
}
