// Eeljit hicheeliin tuluvluguu: jiliin tuluvlultuus hicheel songoh -> AI noorog -> bagsh zasna -> Word tatna.
// Noorog zuvhun ene browser-t (localStorage) hadgalagdana, serverd hadgalahgui.
import { useCallback, useEffect, useMemo, useState } from 'react'
import { api, type Session } from '../../api/client'
import type { LessonCatalog, LessonPlan, LessonStage, LessonTask, LessonTaskLevel, TextbookSource } from '../../api/types'

const LEVELS: { key: LessonTaskLevel; label: string; hint: string }[] = [
  { key: 'knowledge', label: 'Мэдлэг ойлголт', hint: 'Тодорхойлолт, томьёо, энгийн хэрэглээ' },
  { key: 'application', label: 'Хэрэглээ, асуудал шийдвэрлэх', hint: 'Ахуй амьдралын бодлого' },
  { key: 'thinking', label: 'Сэтгэн бодох', hint: 'Үндэслэх, харьцуулах, олон аргаар' },
]

const draftKey = (lessonId: string) => `eduisland.lessonplan.${lessonId}`

function loadDraft(lessonId: string): LessonPlan | null {
  try {
    const raw = localStorage.getItem(draftKey(lessonId))
    return raw ? (JSON.parse(raw) as LessonPlan) : null
  } catch {
    return null
  }
}

function saveDraft(lessonId: string, p: LessonPlan | null) {
  try {
    if (p) localStorage.setItem(draftKey(lessonId), JSON.stringify(p))
    else localStorage.removeItem(draftKey(lessonId))
  } catch {
    // localStorage haagdsan bol zugeer (noorog hadgalagdahgui)
  }
}

export function LessonPlanPage({ session, teacherName }: { session: Session | null; teacherName: string | null }) {
  const [cat, setCat] = useState<LessonCatalog | null>(null)
  const [unitId, setUnitId] = useState('')
  const [lessonId, setLessonId] = useState('')
  const [minutes, setMinutes] = useState<40 | 80>(40)
  const [method, setMethod] = useState('Сурагчдыг 5-6 багт хувааж багаар болон хосоор ажиллуулах')
  const [note, setNote] = useState('')
  const [plan, setPlan] = useState<LessonPlan | null>(null)
  const [sources, setSources] = useState<TextbookSource[]>([])
  const [warnings, setWarnings] = useState<string[]>([])
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [approver, setApprover] = useState('')
  const [teacher, setTeacher] = useState(teacherName ?? '')
  const [downloading, setDownloading] = useState(false)

  useEffect(() => {
    if (!session) return
    api
      .lessonCatalog(session)
      .then((c) => {
        setCat(c)
        const first = c.units.find((u) => u.lessons.some((l) => l.code))
        if (first) setUnitId(first.id)
      })
      .catch((e) => setError(e instanceof Error ? e.message : 'Алдаа'))
  }, [session])

  const unit = useMemo(() => cat?.units.find((u) => u.id === unitId) ?? null, [cat, unitId])
  const lesson = useMemo(() => unit?.lessons.find((l) => l.id === lessonId) ?? null, [unit, lessonId])

  useEffect(() => {
    if (unit && !unit.lessons.some((l) => l.id === lessonId)) setLessonId(unit.lessons[0]?.id ?? '')
  }, [unit, lessonId])

  // hicheel solihod umnu hadgalsan noorgiig achaalna
  useEffect(() => {
    if (!lessonId) return
    const d = loadDraft(lessonId)
    setPlan(d)
    setWarnings([])
    setSources([])
    if (d) setMinutes(d.minutes === 80 ? 80 : 40)
  }, [lessonId])

  const update = useCallback(
    (fn: (p: LessonPlan) => LessonPlan) => {
      setPlan((p) => {
        if (!p) return p
        const n = fn(p)
        saveDraft(lessonId, n)
        return n
      })
    },
    [lessonId],
  )

  const generate = async () => {
    if (!session || !lesson) return
    if (plan && !window.confirm('Одоогийн ноорог устаж, шинээр гарна. Үргэлжлүүлэх үү?')) return
    setBusy(true)
    setError(null)
    try {
      const r = await api.lessonGenerate(session, { lesson_id: lesson.id, minutes, method, note })
      setPlan(r.plan)
      saveDraft(lesson.id, r.plan)
      setWarnings(r.warnings)
      setSources(r.sources)
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    } finally {
      setBusy(false)
    }
  }

  const download = async () => {
    if (!session || !plan) return
    setDownloading(true)
    setError(null)
    try {
      const { blob, filename } = await api.lessonDocx(session, { plan, approver, teacher, class_name: '' })
      const url = URL.createObjectURL(blob)
      const a = document.createElement('a')
      a.href = url
      a.download = filename
      a.click()
      URL.revokeObjectURL(url)
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    } finally {
      setDownloading(false)
    }
  }

  if (!session) {
    return (
      <div className="page">
        <header className="page__head"><h1>Ээлжит хичээл</h1></header>
        <div className="notice">Тест fixture горимд ажиллахгүй. Backend-тэй ангиар нэвтэрнэ үү.</div>
      </div>
    )
  }

  const total = plan?.stages.reduce((s, x) => s + (Number(x.minutes) || 0), 0) ?? 0

  return (
    <div className="page page--wide">
      <header className="page__head">
        <h1>Ээлжит хичээлийн төлөвлөгөө</h1>
      </header>

      <section className="card form ai-box">
        <h3>1. Хичээл сонгох</h3>
        {!cat && !error && <p className="muted small">Жилийн төлөвлөлтийг ачаалж байна…</p>}
        {cat && (
          <>
            <div className="form-row">
              <label className="field field--grow">
                <span>Нэгж хичээл</span>
                <select value={unitId} onChange={(e) => setUnitId(e.target.value)}>
                  {cat.units.map((u) => (
                    <option key={u.id} value={u.id}>{`${u.term} · ${u.name} (${u.hours} цаг)`}</option>
                  ))}
                </select>
              </label>
            </div>
            <div className="form-row">
              <label className="field field--grow">
                <span>Ээлжит хичээл</span>
                <select value={lessonId} onChange={(e) => setLessonId(e.target.value)}>
                  {unit?.lessons.map((l) => (
                    <option key={l.id} value={l.id}>
                      {`${l.no}. ${l.code ?? ''} ${l.objective}`.slice(0, 140)}
                      {loadDraft(l.id) ? ' ✓' : ''}
                    </option>
                  ))}
                </select>
              </label>
              <label className="field field--sm">
                <span>Хугацаа</span>
                <select value={minutes} onChange={(e) => setMinutes(Number(e.target.value) === 80 ? 80 : 40)}>
                  <option value={40}>40 минут</option>
                  <option value={80}>80 минут</option>
                </select>
              </label>
            </div>
            {lesson && (
              <p className="small">
                <strong>Суралцахуйн зорилт {lesson.code ?? ''}:</strong> {lesson.objective}
                {lesson.textbook_pages.length > 0 && <span className="muted"> · Төлөвлөлтөд: СБ х.{lesson.textbook_pages.join(', ')}</span>}
                {lesson.week ? <span className="muted"> · {lesson.week}-р 7 хоног</span> : null}
              </p>
            )}
            <label className="field">
              <span>Сургалт явуулах хэлбэр, арга зүй</span>
              <input value={method} onChange={(e) => setMethod(e.target.value)} maxLength={300} />
            </label>
            <label className="field">
              <span>Нэмэлт хүсэлт (заавал биш)</span>
              <textarea value={note} onChange={(e) => setNote(e.target.value)} rows={2} maxLength={500}
                placeholder="ж: Сурагчид бутархайг сул мэддэг, практик ажил оруулаарай" />
            </label>
            <div className="btn-row">
              <button type="button" className="btn btn--primary" onClick={generate} disabled={busy || !lesson}>
                {busy ? 'AI бэлтгэж байна… (30-60 сек)' : plan ? 'AI-аар дахин гаргах' : 'AI-аар ноорог гаргах'}
              </button>
            </div>
            <p className="muted small">
              AI руу зөвхөн суралцахуйн зорилт, удирдамж, сурах бичгийн хуудас очно. Сурагчийн мэдээлэл илгээхгүй.
              Эх сурвалж: {cat.source.year_plan}; {cat.source.guide}; {cat.source.textbook}.
            </p>
          </>
        )}
        {error && <div className="notice notice--error">{error}</div>}
      </section>

      {plan && (
        <>
          <section className="card form">
            <div className="row-between">
              <h3>2. Ноорог засах <span className="tag tag--brass">AI ноорог — шалгаж батална уу</span></h3>
              <button type="button" className="btn btn--ghost btn--sm" onClick={() => { if (window.confirm('Ноорог устгах уу?')) { saveDraft(lessonId, null); setPlan(null) } }}>
                Ноорог устгах
              </button>
            </div>
            {warnings.length > 0 && <div className="notice">{warnings.join(' · ')}</div>}
            {sources.length > 0 && (
              <p className="small"><strong>Ашигласан эх сурвалж:</strong> {sources.map((s) => (s.page ? `${s.book}, х.${s.page}` : `${s.book} (${s.chapter})`)).join(' · ')}</p>
            )}
            <div className="form-row">
              <label className="field field--grow">
                <span>Хичээлийн сэдэв</span>
                <input value={plan.topic} onChange={(e) => update((p) => ({ ...p, topic: e.target.value }))} maxLength={200} />
              </label>
              <label className="field field--sm">
                <span>Хугацаа (мин)</span>
                <input value={plan.minutes} readOnly />
              </label>
            </div>
            <label className="field">
              <span>Сурах үйл ажиллагааны зорилго</span>
              <textarea rows={2} value={plan.goal} onChange={(e) => update((p) => ({ ...p, goal: e.target.value }))} maxLength={1000} />
            </label>
            <label className="field">
              <span>Сургалт явуулах хэлбэр, арга зүй</span>
              <input value={plan.method} onChange={(e) => update((p) => ({ ...p, method: e.target.value }))} maxLength={500} />
            </label>
            <label className="field">
              <span>Хэрэглэгдэхүүн</span>
              <input value={plan.materials} onChange={(e) => update((p) => ({ ...p, materials: e.target.value }))} maxLength={800} />
            </label>
          </section>

          <section className="card form">
            <div className="row-between">
              <h3>Хичээлийн явц</h3>
              <span className={`tag ${total === plan.minutes ? '' : 'tag--err'}`}>{total} / {plan.minutes} минут</span>
            </div>
            {plan.stages.map((s, i) => (
              <StageEditor
                key={i}
                stage={s}
                onChange={(ns) => update((p) => ({ ...p, stages: p.stages.map((x, j) => (j === i ? ns : x)) }))}
              />
            ))}
          </section>

          <section className="card form">
            <h3>Жишиг даалгавар (3 түвшин)</h3>
            {LEVELS.map((lv) => (
              <TaskLevel
                key={lv.key}
                label={lv.label}
                hint={lv.hint}
                tasks={plan.tasks[lv.key] ?? []}
                onChange={(ts) => update((p) => ({ ...p, tasks: { ...p.tasks, [lv.key]: ts } }))}
              />
            ))}
          </section>

          <section className="card form">
            <h3>Бие даалт, гэрийн даалгавар, үнэлгээ</h3>
            <label className="field">
              <span>Сурагчдын бие даан гүйцэтгэх даалгавар</span>
              <textarea rows={2} value={plan.independent} onChange={(e) => update((p) => ({ ...p, independent: e.target.value }))} maxLength={800} />
            </label>
            <label className="field">
              <span>Гэрийн даалгавар</span>
              <textarea rows={2} value={plan.homework} onChange={(e) => update((p) => ({ ...p, homework: e.target.value }))} maxLength={800} />
            </label>
            <label className="field">
              <span>Үнэлгээний шалгуур (мөр бүрт нэг)</span>
              <textarea rows={3} value={plan.criteria.join('\n')}
                onChange={(e) => update((p) => ({ ...p, criteria: e.target.value.split('\n').slice(0, 8) }))} />
            </label>
          </section>

          <section className="card form">
            <h3>3. Word файл татах</h3>
            <div className="form-row">
              <label className="field field--grow">
                <span>Батлах сургалтын менежер</span>
                <input value={approver} onChange={(e) => setApprover(e.target.value)} maxLength={80} placeholder="ж: Э.Батчимэг" />
              </label>
              <label className="field field--grow">
                <span>Багш</span>
                <input value={teacher} onChange={(e) => setTeacher(e.target.value)} maxLength={80} />
              </label>
              <button type="button" className="btn btn--primary align-end" onClick={download} disabled={downloading || total !== plan.minutes}>
                {downloading ? 'Бэлтгэж байна…' : 'Word (.docx) татах'}
              </button>
            </div>
            {total !== plan.minutes && <p className="small notice--error">Үе шатын минутын нийлбэр {plan.minutes} байх ёстой.</p>}
            <p className="muted small">Ноорог энэ browser-т автоматаар хадгалагдана. Word файлыг сургуулийн загвараар нээж цааш засаж болно.</p>
          </section>
        </>
      )}
    </div>
  )
}

function StageEditor({ stage, onChange }: { stage: LessonStage; onChange: (s: LessonStage) => void }) {
  return (
    <div className="lp-stage">
      <div className="form-row">
        <label className="field field--grow">
          <span>Үйлийн алхам</span>
          <input value={stage.name} onChange={(e) => onChange({ ...stage, name: e.target.value })} maxLength={120} />
        </label>
        <label className="field field--sm">
          <span>Минут</span>
          <input type="number" min={0} max={80} value={stage.minutes}
            onChange={(e) => onChange({ ...stage, minutes: Math.max(0, Math.min(80, Number(e.target.value) || 0)) })} />
        </label>
      </div>
      <div className="lp-cols">
        <label className="field">
          <span>Багшийн дэмжлэг</span>
          <textarea rows={6} value={stage.teacher} onChange={(e) => onChange({ ...stage, teacher: e.target.value })} maxLength={4000} />
        </label>
        <label className="field">
          <span>Сурагчийн үйл ажиллагаа</span>
          <textarea rows={6} value={stage.student} onChange={(e) => onChange({ ...stage, student: e.target.value })} maxLength={4000} />
        </label>
      </div>
      <label className="field">
        <span>Ашиглах материал, анхаарах зүйл</span>
        <input value={stage.notes} onChange={(e) => onChange({ ...stage, notes: e.target.value })} maxLength={1500} />
      </label>
    </div>
  )
}

function TaskLevel({ label, hint, tasks, onChange }: { label: string; hint: string; tasks: LessonTask[]; onChange: (t: LessonTask[]) => void }) {
  const set = (i: number, t: LessonTask) => onChange(tasks.map((x, j) => (j === i ? t : x)))
  return (
    <div className="lp-level">
      <div className="row-between">
        <strong>{label}</strong>
        <span className="muted small">{hint}</span>
      </div>
      {tasks.length === 0 && <p className="muted small">Даалгавар алга. Доороос нэмнэ үү.</p>}
      {tasks.map((t, i) => (
        <div key={i} className="lp-task">
          <label className="field field--grow">
            <span>{i + 1}. Даалгавар</span>
            <textarea rows={2} value={t.text} onChange={(e) => set(i, { ...t, text: e.target.value })} maxLength={1500} />
          </label>
          <div className="form-row">
            <label className="field field--grow">
              <span>Хариу</span>
              <input value={t.answer} onChange={(e) => set(i, { ...t, answer: e.target.value })} maxLength={500} />
            </label>
            <label className="field">
              <span>Эх сурвалж</span>
              <input value={t.source} onChange={(e) => set(i, { ...t, source: e.target.value })} maxLength={120} />
            </label>
            <button type="button" className="btn btn--ghost btn--sm align-end" onClick={() => onChange(tasks.filter((_, j) => j !== i))}>Устгах</button>
          </div>
        </div>
      ))}
      {tasks.length < 4 && (
        <button type="button" className="btn btn--ghost btn--sm" onClick={() => onChange([...tasks, { text: '', answer: '', source: 'Багш' }])}>
          + Даалгавар нэмэх
        </button>
      )}
    </div>
  )
}
