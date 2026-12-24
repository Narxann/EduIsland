import type { ReactNode } from 'react'
import type { ClassInfo } from '../api/types'
import { NAV, type Route } from './nav'

interface Props {
  route: Route
  onNavigate: (r: Route) => void
  classLabel: string
  classCode: string
  isFixture: boolean
  onLogout: () => void
  userName: string | null
  classes: ClassInfo[]
  onSwitchClass: (code: string) => void
  children: ReactNode
}

export function AppShell({ route, onNavigate, classLabel, classCode, isFixture, onLogout, userName, classes, onSwitchClass, children }: Props) {
  return (
    <div className="shell">
      <aside className="sidebar">
        <div className="brand">
          <img src="/favicon.svg" alt="" width={34} height={34} />
          <span>
            <strong>EduIsland</strong>
            <small>Багшийн орчин</small>
          </span>
        </div>
        <nav className="nav" aria-label="Үндсэн цэс">
          {NAV.map((n) => (
            <a
              key={n.id}
              href={`#/${n.id}`}
              className={`nav__item${route === n.id ? ' is-active' : ''}`}
              aria-current={route === n.id ? 'page' : undefined}
              onClick={(e) => {
                e.preventDefault()
                onNavigate(n.id)
              }}
            >
              <svg viewBox="0 0 20 20" aria-hidden><path d={n.icon} fill="none" stroke="currentColor" strokeWidth="1.5" strokeLinejoin="round" strokeLinecap="round" /></svg>
              <span>{n.label}</span>
              {n.phase && <small className="nav__phase">{n.phase}-р шат</small>}
            </a>
          ))}
        </nav>
        <div className="sidebar__foot">
          {isFixture && <div className="fixture-flag">ТЕСТ FIXTURE · бодит өгөгдөл биш</div>}
          <div className="class-chip">
            <span className="class-chip__name">{classLabel}</span>
            <span className="mono">{classCode}</span>
            {userName && <span className="class-chip__user">{userName}</span>}
          </div>
          <button type="button" className="btn btn--ghost btn--block" onClick={onLogout}>
            Гарах
          </button>
        </div>
      </aside>
      <main className="main">
        <div className="classbar" role="region" aria-label="Одоогийн анги">
          <span className="classbar__label">Анги</span>
          {classes.length > 1 ? (
            <select className="classbar__select" value={classCode} onChange={(e) => onSwitchClass(e.target.value)} aria-label="Анги солих">
              {classes.map((c) => <option key={c.class_code} value={c.class_code}>{c.name} анги</option>)}
            </select>
          ) : (
            <strong className="classbar__name">{classLabel}</strong>
          )}
          <span className="mono muted small">{classCode}</span>
          {classes.length > 1 && <span className="muted small">· {classes.length} анги</span>}
          <span className="spacer" />
          {userName && <span className="muted small">{userName}</span>}
        </div>
        {/* angi solihod huudas dotorh tuluv (neesen daalgavar g.m.) shineer achaalagdana */}
        <div className="main__body" key={classCode}>{children}</div>
      </main>
    </div>
  )
}
