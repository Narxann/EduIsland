// Daalgavar (Phase 3): jagsaalt -> uusgeh/zasah -> delgerengui (guitsetgel, hariult shalgah).
import { useCallback, useEffect, useState } from 'react'
import { api, type Session } from '../../api/client'
import type { Assignment, AssignmentStatus, ClassInfo, ClassroomStudent, CurriculumSubject, Group } from '../../api/types'
import { formatDateTime } from '../../lib/format'
import { AssignmentDetailView } from './AssignmentDetailView'
import { AssignmentEditor } from './AssignmentEditor'
import { KIND_LABEL, targetText } from './labels'

type View = { name: 'list' } | { name: 'new'; targets: string[] | null } | { name: 'edit'; a: Assignment } | { name: 'detail'; id: string }

interface Props {
  session: Session | null
  students: ClassroomStudent[]
  initialTargets: string[] | null
  onTargetsConsumed: () => void
  classes: ClassInfo[]
}

const TABS: { id: AssignmentStatus; label: string }[] = [
  { id: 'published', label: 'Идэвхтэй' },
  { id: 'draft', label: 'Ноорог' },
  { id: 'archived', label: 'Архив' },
]

export function AssignmentsPage({ session, students, initialTargets, onTargetsConsumed, classes }: Props) {
  const [view, setView] = useState<View>(() => (initialTargets ? { name: 'new', targets: initialTargets } : { name: 'list' }))
  const [list, setList] = useState<Assignment[] | null>(null)
  const [groups, setGroups] = useState<Group[]>([])
  const [curr, setCurr] = useState<CurriculumSubject[]>([])
  const [tab, setTab] = useState<AssignmentStatus>('published')
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    if (initialTargets) {
      setView({ name: 'new', targets: initialTargets })
      onTargetsConsumed()
    }
  }, [initialTargets, onTargetsConsumed])

  const load = useCallback(async () => {
    if (!session) return
    try {
      const [a, g, c] = await Promise.all([api.assignments(session), api.groups(session), api.curriculum(session)])
      setList(a)
      setGroups(g)
      setCurr(c)
      setError(null)
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа гарлаа')
    }
  }, [session])

  useEffect(() => {
    void load()
  }, [load])

  if (!session) {
    return (
      <div className="page">
        <header className="page__head"><h1>Даалгавар</h1></header>
        <div className="notice">Тест fixture горимд даалгаврын систем ажиллахгүй. Backend-тэй ангиар нэвтэрнэ үү.</div>
      </div>
    )
  }

  if (view.name === 'new' || view.name === 'edit') {
    return (
      <AssignmentEditor
        session={session}
        students={students}
        groups={groups}
        curriculum={curr}
        initial={view.name === 'edit' ? view.a : null}
        initialTargets={view.name === 'new' ? view.targets : null}
        onGroupsChanged={setGroups}
        onDone={(id, published) => {
          void load()
          if (published && id) setTab('published')
          else setTab('draft')
          setView(id && published ? { name: 'detail', id } : { name: 'list' })
        }}
        onCancel={() => setView({ name: 'list' })}
      />
    )
  }

  if (view.name === 'detail') {
    return (
      <AssignmentDetailView
        classes={classes}
        session={session}
        id={view.id}
        students={students}
        groups={groups}
        onBack={() => {
          void load()
          setView({ name: 'list' })
        }}
        onEdit={(a) => setView({ name: 'edit', a })}
      />
    )
  }

  const shown = (list ?? []).filter((a) => a.status === tab)
  return (
    <div className="page page--wide">
      <header className="page__head">
        <h1>Даалгавар</h1>
        <span className="spacer" />
        <button type="button" className="btn btn--primary" onClick={() => setView({ name: 'new', targets: null })}>
          + Шинэ даалгавар
        </button>
      </header>
      {error && <div className="notice notice--error">{error}</div>}
      <div className="chips" role="tablist">
        {TABS.map((t) => (
          <button key={t.id} type="button" role="tab" aria-selected={tab === t.id} className={`chip${tab === t.id ? ' is-active' : ''}`} onClick={() => setTab(t.id)}>
            {t.label} <span className="muted">({(list ?? []).filter((a) => a.status === t.id).length})</span>
          </button>
        ))}
      </div>
      {!list && !error && <div className="skeleton-list"><span /><span /></div>}
      {list && shown.length === 0 && (
        <div className="empty">
          {tab === 'published' ? 'Идэвхтэй даалгавар алга. "Шинэ даалгавар" дээр дарж үүсгэнэ үү.' : tab === 'draft' ? 'Ноорог алга.' : 'Архив хоосон.'}
        </div>
      )}
      <div className="assign-list">
        {shown.map((a) => (
          <button key={a.assignment_id} type="button" className="assign-card" onClick={() => setView({ name: 'detail', id: a.assignment_id })}>
            <span className="assign-card__top">
              <span className={`tag ${a.kind === 'game_level' ? 'tag--academy' : ''}`}>{KIND_LABEL[a.kind]}</span>
              {a.source === 'ai' && <span className="tag tag--brass">AI ноорог</span>}
              {a.overdue && a.status === 'published' && <span className="tag tag--warn">Хугацаа өнгөрсөн</span>}
            </span>
            <strong className="assign-card__title">{a.title}</strong>
            <span className="muted small">
              {targetText(a, students, groups)} · {a.deadline ? `Хугацаа: ${formatDateTime(a.deadline)}` : 'Хугацаагүй'}
            </span>
            {a.status !== 'draft' && (
              <span className="assign-card__progress">
                <span className="bars__track"><span style={{ width: `${(a.completion ?? 0) * 100}%` }} /></span>
                <span className="small">{a.done_count}/{a.target_count}</span>
              </span>
            )}
          </button>
        ))}
      </div>
    </div>
  )
}
