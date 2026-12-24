import { useCallback, useEffect, useMemo, useState } from 'react'
import { api, type Account, type Session } from './api/client'
import type { ClassInfo } from './api/types'
import { ChangePasswordPage, LoginPage } from './auth/LoginPage'
import { clearSession, loadAccount, loadSession, saveAccount, saveSession } from './auth/session'
import { AdminApp } from './features/admin/AdminApp'
import { fixtureSize } from './features/classroom/fixtureFlag'
import { ClassroomPage } from './features/classroom/ClassroomPage'
import type { DataSource } from './features/classroom/useClassroom'
import { ProgressPage } from './features/progress/ProgressPage'
import { AssignmentsPage } from './features/assignments/AssignmentsPage'
import { DashboardPage } from './features/dashboard/DashboardPage'
import { AiPage } from './features/ai/AiPage'
import { LessonPlanPage } from './features/lessons/LessonPlanPage'
import { useClassroom } from './features/classroom/useClassroom'
import { AppShell } from './layout/AppShell'
import { routeFromHash, type Route } from './layout/nav'
import { SettingsPage } from './pages/SettingsPage'

export function App() {
  const fx = useMemo(() => fixtureSize(), [])
  const [session, setSession] = useState<Session | null>(() => (fx == null ? loadSession() : null))
  const [account, setAccount] = useState<Account | null>(() => (fx == null ? loadAccount() : null))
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
    const tok = loadAccount()?.token
    if (tok) void api.logout(tok).catch(() => undefined)
    clearSession()
    setSession(null)
    setAccount(null)
  }, [])

  const applyAccount = useCallback((a: Account, keepClass?: string) => {
    saveAccount(a)
    setAccount(a)
    const code = a.classes.find((c) => c.class_code === keepClass)?.class_code ?? a.classes[0]?.class_code
    if (a.user.role === 'teacher' && code) {
      const s: Session = { classCode: code, token: a.token, mode: 'account' }
      saveSession(s)
      setSession(s)
    } else {
      saveSession(null)
      setSession(null)
    }
  }, [])

  // dahin achaalahad bagshiin session huchintei esehiig shalgana (dusaasan bol garna)
  useEffect(() => {
    const a = loadAccount()
    if (!a || fx != null) return
    api
      .me(a.token)
      .then((m) => applyAccount({ token: a.token, user: m.user, classes: m.classes }, loadSession()?.classCode))
      .catch(() => logout())
  }, [fx, logout, applyAccount])

  const source: DataSource | null = useMemo(
    () => (fx != null ? { kind: 'fixture', fixtureSize: fx } : session ? { kind: 'api', session } : null),
    [fx, session],
  )

  if (fx == null && account) {
    if (account.user.must_change_password) {
      return (
        <ChangePasswordPage
          account={account}
          onLogout={logout}
          onDone={() => applyAccount({ ...account, user: { ...account.user, must_change_password: false } }, session?.classCode)}
        />
      )
    }
    if (account.user.role === 'admin') return <AdminApp account={account} onLogout={logout} />
    if (!account.classes.length) {
      return (
        <div className="login login--single">
          <div className="login__form card">
            <h2>Анги оноогоогүй байна</h2>
            <p className="small">{account.user.display_name}, танд одоогоор анги оноогоогүй байна. Сургуулийн админд хандаж ангиа оноолгоно уу.</p>
            <button type="button" className="btn btn--ghost btn--block" onClick={logout}>Гарах</button>
          </div>
        </div>
      )
    }
  }

  if (!source) {
    return (
      <LoginPage
        onAccount={(a) => {
          applyAccount(a)
          window.location.hash = '#/classroom'
        }}
        onLegacy={(s) => {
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
      classLabel={account?.classes.find((c) => c.class_code === code)?.name ? `${account.classes.find((c) => c.class_code === code)!.name} анги` : className}
      classCode={code}
      isFixture={source.kind === 'fixture'}
      onLogout={logout}
      userName={account?.user.display_name ?? null}
      classes={account?.classes ?? []}
      onSwitchClass={(c) => {
        if (!account) return
        // angi solihod odoogiin huudsandaa vldene (umnu ni 3D angi ruu butsaadag baisan)
        applyAccount(account, c)
      }}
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
      {route === 'settings' && <SettingsPage onLogout={logout} session={source.kind === 'api' ? source.session ?? null : null} />}
      {route === 'assignments' && <AssignmentsRoute source={source} targets={assignTargets} onConsumed={clearTargets} classes={account?.classes ?? []} />}
      {route === 'lessons' && <LessonPlanPage session={source.kind === 'api' ? source.session ?? null : null} teacherName={account?.user.display_name ?? null} />}
      {route === 'dashboard' && <DashboardPage session={source.kind === 'api' ? source.session ?? null : null} />}
      {route === 'ai' && <AiPage session={source.kind === 'api' ? source.session ?? null : null} onGenerateAssignment={() => {
            setAssignTargets([])
            navigate('assignments')
          }} />}
    </AppShell>
  )
}

function AssignmentsRoute({ source, targets, onConsumed, classes }: { source: DataSource; targets: string[] | null; onConsumed: () => void; classes: ClassInfo[] }) {
  const { data } = useClassroom(source)
  return (
    <AssignmentsPage
      session={source.kind === 'api' ? source.session ?? null : null}
      students={data?.students ?? []}
      initialTargets={targets}
      onTargetsConsumed={onConsumed}
      classes={classes}
    />
  )
}
