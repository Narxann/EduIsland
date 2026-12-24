// Hevleh haragdaltai zasvar: tuluvluguu yag Word deer garah shig A4 huudsan deer haragdana,
// nvd bvr deer darj shuud zasna. Zasvar 1.2 sek-iin daraa serverd hadgalagdana.
// Zvvn talyn jagsaaltaar negjiin hicheel hoorond shiljine (shiljihees umnu hadgalaagvi zasvaryg shuud hadgalna).
import { useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react'
import { ApiError, api, type Session } from '../../api/client'
import type { LessonPlan, LessonTask, LessonUnit } from '../../api/types'
import { MethodPicker } from './MethodPicker'
import { LEVELS, clock, saveBlob, splitMethods, type LessonPrefs, type Mode } from './lessonUtil'

type SaveState = { kind: 'idle' } | { kind: 'saving' } | { kind: 'saved'; at: number } | { kind: 'error'; text: string }

interface Props {
  session: Session
  unit: LessonUnit
  lessonId: string
  saved: Map<string, number>
  prefs: LessonPrefs
  setPrefs: (p: Partial<LessonPrefs>) => void
  methodsAll: string[]
  onSelect: (id: string) => void
  onBack: () => void
  onSaved: (id: string, ts: number) => void
  onDeleted: (id: string) => void
}

export function SheetEditor({ session, unit, lessonId, saved, prefs, setPrefs, methodsAll, onSelect, onBack, onSaved, onDeleted }: Props) {
  const [plan, setPlan] = useState<LessonPlan | null>(null)
  const [loading, setLoading] = useState(true)
  const [save, setSave] = useState<SaveState>({ kind: 'idle' })
  const [busy, setBusy] = useState<Mode | 'docx' | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [warnings, setWarnings] = useState<string[]>([])
  const [suggested, setSuggested] = useState<string[]>([])
  const timer = useRef<number | null>(null)
  const pending = useRef<{ id: string; plan: LessonPlan } | null>(null)
  const lesson = unit.lessons.find((l) => l.id === lessonId) ?? null

  const persist = useCallback(async (id: string, p: LessonPlan) => {
    setSave({ kind: 'saving' })
    try {
      const r = await api.lessonSave(session, id, p)
      if (pending.current?.plan === p) pending.current = null
      setSave({ kind: 'saved', at: r.updated_at })
      onSaved(id, r.updated_at)
    } catch (e) {
      setSave({ kind: 'error', text: e instanceof Error ? e.message : 'Алдаа' })
    }
  }, [session, onSaved])

  // hadgalaagvi zasvar bol shuud ilgeene (hicheel solih, butsah, haah)
  const flush = useCallback(() => {
    if (timer.current) window.clearTimeout(timer.current)
    timer.current = null
    const p = pending.current
    if (p) void persist(p.id, p.plan)
  }, [persist])

  useEffect(() => () => flush(), [flush])

  useEffect(() => {
    let alive = true
    setLoading(true)
    setPlan(null)
    setWarnings([])
    setError(null)
    setSave({ kind: 'idle' })
    api.lessonSaved(session, lessonId)
      .then((r) => { if (alive) { setPlan(r.plan); setSave({ kind: 'saved', at: r.updated_at }) } })
      .catch((e) => { if (alive && !(e instanceof ApiError && e.status === 404)) setError(e instanceof Error ? e.message : 'Алдаа') })
      .finally(() => { if (alive) setLoading(false) })
    api.lessonMethods(session, lessonId).then((r) => { if (alive) setSuggested(r.suggested) }).catch(() => undefined)
    return () => { alive = false }
  }, [session, lessonId])

  const update = useCallback((fn: (p: LessonPlan) => LessonPlan) => {
    setPlan((p) => {
      if (!p) return p
      const n = fn(p)
      pending.current = { id: lessonId, plan: n }
      if (timer.current) window.clearTimeout(timer.current)
      timer.current = window.setTimeout(() => { timer.current = null; void persist(lessonId, n) }, 1200)
      setSave({ kind: 'saving' })
      return n
    })
  }, [lessonId, persist])

  const make = async (mode: Mode) => {
    if (plan && !window.confirm('Одоогийн төлөвлөгөө болон таны засвар устаж, шинээр гарна. Үргэлжлүүлэх үү?')) return
    if (timer.current) window.clearTimeout(timer.current)
    pending.current = null
    setBusy(mode)
    setError(null)
    try {
      const methods = plan ? splitMethods(plan.method) : prefs.methods
      const body = { lesson_id: lessonId, minutes: prefs.minutes, methods, note: '' }
      const r = mode === 'ai' ? await api.lessonGenerate(session, body) : await api.lessonTemplate(session, body)
      setPlan(r.plan)
      setWarnings(r.warnings)
      await persist(lessonId, r.plan)
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    } finally {
      setBusy(null)
    }
  }

  const download = async () => {
    if (!plan) return
    flush()
    setBusy('docx')
    try {
      const { blob, filename } = await api.lessonDocx(session, { plan, approver: prefs.approver, teacher: prefs.teacher, class_name: '' })
      saveBlob(blob, filename)
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    } finally {
      setBusy(null)
    }
  }

  const remove = async () => {
    if (!window.confirm('Энэ хичээлийн төлөвлөгөөг устгах уу? Буцаах боломжгүй.')) return
    if (timer.current) window.clearTimeout(timer.current)
    pending.current = null
    await api.lessonDelete(session, lessonId).catch(() => undefined)
    onDeleted(lessonId)
    setPlan(null)
    setSave({ kind: 'idle' })
  }

  const go = (id: string) => { flush(); onSelect(id) }
  const idx = unit.lessons.findIndex((l) => l.id === lessonId)
  const prev = unit.lessons[idx - 1]
  const next = unit.lessons[idx + 1]
  const total = plan?.stages.reduce((s, x) => s + (Number(x.minutes) || 0), 0) ?? 0

  return (
    <div className="lp-edit">
      <div className="lp-edit__bar">
        <button type="button" className="btn btn--ghost btn--sm" onClick={() => { flush(); onBack() }}>← Хичээлүүд</button>
        <div className="lp-edit__title">
          <strong>{lesson ? `${lesson.no}. ${lesson.code ?? ''}` : ''}</strong>
          <span className="muted"> {unit.name}</span>
        </div>
        <span className={`small ${save.kind === 'error' ? 'text-err' : 'muted'}`} role="status">
          {save.kind === 'saving' ? 'Хадгалж байна…' : save.kind === 'saved' ? `✓ Хадгалсан ${clock(save.at)}` : save.kind === 'error' ? `Хадгалж чадсангүй: ${save.text}` : ''}
        </span>
        <span className="spacer" />
        <button type="button" className="btn btn--ghost btn--sm" disabled={!prev} onClick={() => prev && go(prev.id)} aria-label="Өмнөх хичээл">‹</button>
        <button type="button" className="btn btn--ghost btn--sm" disabled={!next} onClick={() => next && go(next.id)} aria-label="Дараах хичээл">›</button>
        {plan && (
          <button type="button" className="btn btn--primary btn--sm" onClick={() => void download()} disabled={busy === 'docx' || total !== plan.minutes}
            title={total !== plan.minutes ? `Минутын нийлбэр ${plan.minutes} байх ёстой` : undefined}>
            {busy === 'docx' ? 'Бэлтгэж байна…' : 'Word татах'}
          </button>
        )}
      </div>

      <div className="lp-edit__body">
        <nav className="lp-mini" aria-label="Нэгжийн хичээлүүд">
          {unit.lessons.map((l) => (
            <button key={l.id} type="button" className={`lp-mini__item${l.id === lessonId ? ' is-on' : ''}`} onClick={() => go(l.id)} aria-current={l.id === lessonId ? 'page' : undefined}>
              <span className={`lp-dot ${saved.has(l.id) ? 'lp-dot--done' : 'lp-dot--wait'}`} aria-hidden="true" />
              <span className="lp-mini__no">{l.no}</span>
              <span className="lp-mini__text">{l.objective}</span>
            </button>
          ))}
        </nav>

        <div className="lp-edit__main">
          {error && <div className="notice notice--error">{error}</div>}
          {warnings.length > 0 && <div className="notice">{warnings.join(' · ')}</div>}
          {loading && <p className="muted small">Ачаалж байна…</p>}

          {!loading && !plan && lesson && (
            <div className="card lp-empty">
              <h2 className="lp-h2">Энэ хичээлийн төлөвлөгөө хараахан алга</h2>
              <p className="small"><strong>{lesson.code}</strong> {lesson.objective}</p>
              <div className="lp-actions">
                <button type="button" className="btn btn--primary" disabled={!!busy} onClick={() => void make('template')}>{busy === 'template' ? 'Гаргаж байна…' : 'Загвараар гаргах'}</button>
                <button type="button" className="btn" disabled={!!busy} onClick={() => void make('ai')}>{busy === 'ai' ? 'AI бэлтгэж байна… (20-40 сек)' : 'AI-аар гаргах'}</button>
              </div>
            </div>
          )}

          {plan && (
            <>
              <div className="lp-tools">
                <span className="muted small">Нүд бүр дээр дарж шууд засна. Word дээр яг ийм бүтэцтэй гарна.</span>
                <span className="spacer" />
                <button type="button" className="btn btn--ghost btn--sm" disabled={!!busy} onClick={() => void make('template')}>{busy === 'template' ? '…' : 'Загвараар дахин'}</button>
                <button type="button" className="btn btn--ghost btn--sm" disabled={!!busy} onClick={() => void make('ai')}>{busy === 'ai' ? 'AI бэлтгэж байна…' : 'AI-аар дахин'}</button>
                <button type="button" className="btn btn--ghost btn--sm" onClick={() => void remove()}>Устгах</button>
              </div>
              <Sheet plan={plan} update={update} prefs={prefs} setPrefs={setPrefs} suggested={suggested} methodsAll={methodsAll} total={total} />
            </>
          )}
        </div>
      </div>
    </div>
  )
}

function Sheet({ plan, update, prefs, setPrefs, suggested, methodsAll, total }: {
  plan: LessonPlan; update: (fn: (p: LessonPlan) => LessonPlan) => void; prefs: LessonPrefs; setPrefs: (p: Partial<LessonPrefs>) => void
  suggested: string[]; methodsAll: string[]; total: number
}) {
  const set = <K extends keyof LessonPlan>(k: K, v: LessonPlan[K]) => update((p) => ({ ...p, [k]: v }))
  const setTasks = (key: string, ts: LessonTask[]) => update((p) => ({ ...p, tasks: { ...p.tasks, [key]: ts } }))
  return (
    <article className="sheet" aria-label="Ээлжит хичээлийн хөтөлбөр">
      <div className="sheet__approve">
        <strong>БАТЛАВ:</strong>
        <div>
          <strong>СУРГАЛТЫН МЕНЕЖЕР ..........</strong>{' '}
          <input className="sheet__inline" value={prefs.approver} onChange={(e) => setPrefs({ approver: e.target.value })} placeholder="нэр" maxLength={80} aria-label="Батлах менежер" />
        </div>
      </div>
      <h2 className="sheet__title">Ээлжит хичээлийн хөтөлбөр-{plan.lesson_no}</h2>

      <dl className="sheet__rows">
        <dt>Багш</dt>
        <dd><input className="sheet__inline sheet__inline--wide" value={prefs.teacher} onChange={(e) => setPrefs({ teacher: e.target.value })} maxLength={80} aria-label="Багш" /></dd>
        <dt>Нэгж хичээл</dt><dd>{plan.unit}</dd>
        <dt>Суралцахуйн зорилт</dt><dd>{plan.code} {plan.objective}</dd>
        <dt>Хичээлийн сэдэв</dt>
        <dd className="sheet__topic">
          <AutoText value={plan.topic} onChange={(v) => set('topic', v)} max={200} label="Хичээлийн сэдэв" />
          <span className="sheet__minutes">
            <strong>Судлах хугацаа:</strong>
            <select value={plan.minutes} onChange={(e) => set('minutes', Number(e.target.value) === 80 ? 80 : 40)} aria-label="Судлах хугацаа">
              <option value={40}>40 минут</option>
              <option value={80}>80 минут</option>
            </select>
          </span>
        </dd>
        <dt>Сурах үйл ажиллагааны зорилго</dt>
        <dd><AutoText value={plan.goal} onChange={(v) => set('goal', v)} max={1000} label="Зорилго" /></dd>
        <dt>Сургалт явуулах хэлбэр, арга зүй</dt>
        <dd>
          <MethodPicker compact value={splitMethods(plan.method)} suggested={suggested} all={methodsAll} onChange={(m) => set('method', m.join(', ').slice(0, 500))} />
        </dd>
        <dt>Хэрэглэгдэхүүн</dt>
        <dd><AutoText value={plan.materials} onChange={(v) => set('materials', v)} max={800} label="Хэрэглэгдэхүүн" /></dd>
      </dl>

      <table className="sheet__table">
        <colgroup><col style={{ width: '17%' }} /><col style={{ width: '36%' }} /><col style={{ width: '29%' }} /><col style={{ width: '18%' }} /></colgroup>
        <thead>
          <tr><th colSpan={4} className="sheet__th-main">
            Төлөвлөлт <span className={`sheet__total${total === plan.minutes ? '' : ' is-bad'}`}>{total} / {plan.minutes} минут</span>
          </th></tr>
          <tr><th>Үйлийн алхам, цаг</th><th>Багшийн дэмжлэг</th><th>Сурагчийн үйл ажиллагаа</th><th>Материал, анхаарах зүйл</th></tr>
        </thead>
        <tbody>
          {plan.stages.map((s, i) => {
            const setS = (patch: Partial<typeof s>) => update((p) => ({ ...p, stages: p.stages.map((x, j) => (j === i ? { ...x, ...patch } : x)) }))
            return (
              <tr key={i}>
                <td>
                  <AutoText value={s.name} onChange={(v) => setS({ name: v })} max={120} label="Үйлийн алхам" bold />
                  <span className="sheet__mins">
                    <input type="number" min={0} max={80} value={s.minutes} aria-label="Минут"
                      onChange={(e) => setS({ minutes: Math.max(0, Math.min(80, Number(e.target.value) || 0)) })} /> минут
                  </span>
                </td>
                <td><AutoText value={s.teacher} onChange={(v) => setS({ teacher: v })} max={4000} label="Багшийн дэмжлэг" /></td>
                <td><AutoText value={s.student} onChange={(v) => setS({ student: v })} max={4000} label="Сурагчийн үйл ажиллагаа" /></td>
                <td><AutoText value={s.notes} onChange={(v) => setS({ notes: v })} max={1500} label="Анхаарах зүйл" /></td>
              </tr>
            )
          })}
        </tbody>
      </table>
      {total !== plan.minutes && <p className="small text-err">Үе шатын минутын нийлбэр {plan.minutes} байх ёстой (одоо {total}).</p>}

      <h3 className="sheet__h">Жишиг даалгавар</h3>
      <table className="sheet__table">
        <colgroup><col style={{ width: '20%' }} /><col style={{ width: '56%' }} /><col style={{ width: '24%' }} /></colgroup>
        <thead><tr><th>Түвшин</th><th>Даалгавар</th><th>Хариу / эх сурвалж</th></tr></thead>
        <tbody>
          {LEVELS.map((lv) => {
            const ts = plan.tasks[lv.key] ?? []
            const setT = (i: number, t: LessonTask) => setTasks(lv.key, ts.map((x, j) => (j === i ? t : x)))
            return (
              <tr key={lv.key}>
                <td><strong>{lv.label}</strong><div className="muted small">{lv.hint}</div></td>
                <td>
                  {ts.map((t, i) => (
                    <div key={i} className="sheet__task">
                      <span className="sheet__task-no">{i + 1}.</span>
                      <AutoText value={t.text} onChange={(v) => setT(i, { ...t, text: v })} max={1500} label={`${lv.label} ${i + 1}`} />
                      <button type="button" className="sheet__x" onClick={() => setTasks(lv.key, ts.filter((_, j) => j !== i))} aria-label="Даалгавар устгах">×</button>
                    </div>
                  ))}
                  {ts.length < 4 && (
                    <button type="button" className="link-btn small" onClick={() => setTasks(lv.key, [...ts, { text: '', answer: '', source: 'Багш' }])}>+ даалгавар</button>
                  )}
                </td>
                <td>
                  {ts.map((t, i) => (
                    <div key={i} className="sheet__answer">
                      <AutoText value={t.answer} onChange={(v) => setT(i, { ...t, answer: v })} max={500} label="Хариу" placeholder="хариу" />
                      <AutoText value={t.source} onChange={(v) => setT(i, { ...t, source: v })} max={120} label="Эх сурвалж" small />
                    </div>
                  ))}
                </td>
              </tr>
            )
          })}
        </tbody>
      </table>

      <dl className="sheet__rows sheet__rows--end">
        <dt>Сурагчдын бие даан гүйцэтгэх даалгавар</dt>
        <dd><AutoText value={plan.independent} onChange={(v) => set('independent', v)} max={800} label="Бие даалт" /></dd>
        <dt>Гэрийн даалгавар</dt>
        <dd><AutoText value={plan.homework} onChange={(v) => set('homework', v)} max={800} label="Гэрийн даалгавар" /></dd>
        <dt>Үнэлгээний шалгуур</dt>
        <dd>
          <AutoText value={plan.criteria.join('\n')} onChange={(v) => set('criteria', v.split('\n').slice(0, 8))} label="Үнэлгээний шалгуур" placeholder="мөр бүрт нэг шалгуур" />
        </dd>
      </dl>
    </article>
  )
}

/** Hevlesen tekst shig haragdah, bichihed undur ni uurugduu tomordog textarea */
function AutoText({ value, onChange, max, label, placeholder, bold, small }: {
  value: string; onChange: (v: string) => void; max?: number; label: string; placeholder?: string; bold?: boolean; small?: boolean
}) {
  const ref = useRef<HTMLTextAreaElement>(null)
  useLayoutEffect(() => {
    const el = ref.current
    if (!el) return
    el.style.height = 'auto'
    el.style.height = `${el.scrollHeight}px`
  }, [value])
  return (
    <textarea
      ref={ref}
      className={`autotext${bold ? ' autotext--bold' : ''}${small ? ' autotext--small' : ''}`}
      rows={1}
      value={value}
      maxLength={max}
      aria-label={label}
      placeholder={placeholder ?? 'бичих…'}
      onChange={(e) => onChange(e.target.value)}
    />
  )
}
