import { useCallback, useEffect, useMemo, useState } from 'react'
import type { Session } from './api/client'
import { LoginPage } from './auth/LoginPage'
import { clearSession, loadSession, saveSession } from './auth/session'
import { fixtureSize } from './features/classroom/fixtureFlag'
import { ClassroomPage } from './features/classroom/ClassroomPage'
import type { DataSource } from './features/classroom/useClassroom'
import { ProgressPage } from './features/progress/ProgressPage'
import { AssignmentsPage } from './features/assignments/AssignmentsPage'
import { DashboardPage } from './features/dashboard/DashboardPage'
import { AiPage } from './features/ai/AiPage'
import { useClassroom } from './features/classroom/useClassroom'
import { AppShell } from './layout/AppShell'
import { routeFromHash, type Route } from './layout/nav'
import { SettingsPage } from './pages/SettingsPage'

export function App() {
  const fx = useMemo(() => fixtureSize(), [])
  const [session, setSession] = useState<Session | null>(() => (fx == null ? loadSession() : null))
  const [route, setRoute] = useState<Route>(routeFromHash)
  const [className, setClassName] = useState('Анги')
  const [assignTargets, setAssignTargets] = useState<string[] | null>(null)
  const clearTargets = useCallback(() => setAssignTargets(null), [])

  useEffect(() => {
    const on = () => setRoute(routeFromHash())
    window.addEventListener('hashchange', on)
    return () => window.removeEventListener('hashchange', on)
  }, [])

  const logout = useCallback(() => {
    clearSession()
    setSession(null)
  }, [])

  const source: DataSource | null = useMemo(
    () => (fx != null ? { kind: 'fixture', fixtureSize: fx } : session ? { kind: 'api', session } : null),
    [fx, session],
  )

  if (!source) {
    return (
      <LoginPage
        onLogin={(s) => {
          saveSession(s)
          setSession(s)
          window.location.hash = '#/classroom'
        }}
      />
    )
  }

  const navigate = (r: Route) => {
    window.location.hash = `#/${r}`
  }
  const code = source.kind === 'fixture' ? 'TEST-FIXTURE' : source.session!.classCode

  return (
    <AppShell
      route={route}
      onNavigate={navigate}
      classLabel={className}
      classCode={code}
      isFixture={source.kind === 'fixture'}
      onLogout={logout}
    >
      {route === 'classroom' && <ClassroomPage
          source={source}
          onAuthFailed={logout}
          onClassName={setClassName}
          onAssign={(codes) => {
            setAssignTargets(codes)
            navigate('assignments')
          }}
        />}
      {route === 'progress' && <ProgressPage source={source} />}
      {route === 'settings' && <SettingsPage onLogout={logout} />}
      {route === 'assignments' && <AssignmentsRoute source={source} targets={assignTargets} onConsumed={clearTargets} />}
      {route === 'dashboard' && <DashboardPage session={source.kind === 'api' ? source.session ?? null : null} />}
      {route === 'ai' && <AiPage session={source.kind === 'api' ? source.session ?? null : null} onGenerateAssignment={() => {
            setAssignTargets([])
            navigate('assignments')
          }} />}
    </AppShell>
  )
}

function AssignmentsRoute({ source, targets, onConsumed }: { source: DataSource; targets: string[] | null; onConsumed: () => void }) {
  const { data } = useClassroom(source)
  return (
    <AssignmentsPage
      session={source.kind === 'api' ? source.session ?? null : null}
      students={data?.students ?? []}
      initialTargets={targets}
      onTargetsConsumed={onConsumed}
    />
  )
}
