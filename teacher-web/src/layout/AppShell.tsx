import type { ReactNode } from 'react'
import { NAV, type Route } from './nav'

interface Props {
  route: Route
  onNavigate: (r: Route) => void
  classLabel: string
  classCode: string
  isFixture: boolean
  onLogout: () => void
  children: ReactNode
}

export function AppShell({ route, onNavigate, classLabel, classCode, isFixture, onLogout, children }: Props) {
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
          </div>
          <button type="button" className="btn btn--ghost btn--block" onClick={onLogout}>
            Гарах
          </button>
        </div>
      </aside>
      <main className="main">{children}</main>
    </div>
  )
}
