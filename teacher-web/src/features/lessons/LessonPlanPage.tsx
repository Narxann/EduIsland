// Eeljit hicheeliin tuluvluguu.
// 1) Jagsaalt: negjees olon hicheel songood neg dor gargana (Zagvaraar = AI-gvi, esvel AI-aar).
//    Hicheeliig daraalan neg negeer gargana: Gemini-iin hyazgaart orohgvi, neg ni aldaa ugvul busad ni vrgeljilne.
//    Umnu hadgalsan ("Бэлэн") hicheeliig algasna: bagshiin zasvar dargdahgvi.
// 2) Zasvar: hevleh haragdaltai (A4) huudsan deer shuud zasna, avtomataar serverd hadgalna.
// Noorog bagshiin burtgeltei holbogdoj serverd hadgalagdana (huvaaltsdag komp'yuter deer uldehgvi).
import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import { api, type Session } from '../../api/client'
import type { LessonCatalog, LessonItem } from '../../api/types'
import { MethodPicker } from './MethodPicker'
import { SheetEditor } from './SheetEditor'
import { loadPrefs, saveBlob, savePrefs, schoolWeek, type LessonPrefs, type Mode } from './lessonUtil'
import './lessons.css'

type QStatus = 'wait' | 'run' | 'done' | 'skip' | 'error'
interface QItem { id: string; status: QStatus; msg?: string }

export function LessonPlanPage({ session, teacherName }: { session: Session | null; teacherName: string | null }) {
  const [cat, setCat] = useState<LessonCatalog | null>(null)
  const [unitId, setUnitId] = useState('')
  const [saved, setSaved] = useState<Map<string, number>>(new Map())
  const [selected, setSelected] = useState<Set<string>>(new Set())
  const [prefs, setPrefsState] = useState<LessonPrefs>(() => loadPrefs(teacherName ?? ''))
  const [note, setNote] = useState('')
  const [methodsAll, setMethodsAll] = useState<string[]>([])
  const [suggested, setSuggested] = useState<string[]>([])
  const [queue, setQueue] = useState<QItem[]>([])
  const [running, setRunning] = useState<Mode | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [editId, setEditId] = useState<string | null>(null)
  const [downloading, setDownloading] = useState(false)
  const stop = useRef(false)
  const week = useMemo(() => schoolWeek(), [])

  const setPrefs = (p: Partial<LessonPrefs>) => setPrefsState((old) => {
    const n = { ...old, ...p }
    savePrefs(n)
    return n
  })

  useEffect(() => {
    if (!session) return
    api
      .lessonCatalog(session)
      .then((c) => {
        setCat(c)
        // ene 7 hongiin hicheel orson negjiig ehend neene
        const now = c.units.find((u) => u.lessons.some((l) => l.week === week))
        const first = now ?? c.units.find((u) => u.lessons.some((l) => l.code))
        if (first) setUnitId(first.id)
      })
      .catch((e) => setError(e instanceof Error ? e.message : 'Алдаа'))
    api.lessonSavedList(session).then((l) => setSaved(new Map(l.map((x) => [x.lesson_id, x.updated_at])))).catch(() => undefined)
  }, [session, week])

  const unit = useMemo(() => cat?.units.find((u) => u.id === unitId) ?? null, [cat, unitId])

  // negj solihod songolt arilna, arga zviin sanalyg negjiin ehnii hicheeleer avna
  useEffect(() => {
    setSelected(new Set())
    setQueue([])
    const first = unit?.lessons[0]
    if (!session || !first) return
    api.lessonMethods(session, first.id).then((r) => { setMethodsAll(r.all); setSuggested(r.suggested) }).catch(() => undefined)
  }, [unit, session])

  const onSaved = useCallback((id: string, ts: number) => setSaved((m) => new Map(m).set(id, ts)), [])
  const onDeleted = useCallback((id: string) => setSaved((m) => { const n = new Map(m); n.delete(id); return n }), [])

  if (!session) {
    return (
      <div className="page">
        <header className="page__head"><h1>Ээлжит хичээл</h1></header>
        <div className="notice">Тест fixture горимд ажиллахгүй. Backend-тэй ангиар нэвтэрнэ үү.</div>
      </div>
    )
  }

  if (editId && unit) {
    return (
      <SheetEditor
        session={session}
        unit={unit}
        lessonId={editId}
        saved={saved}
        prefs={prefs}
        setPrefs={setPrefs}
        methodsAll={methodsAll}
        onSelect={setEditId}
        onBack={() => setEditId(null)}
        onSaved={onSaved}
        onDeleted={onDeleted}
      />
    )
  }

  const lessons = unit?.lessons ?? []
  const toggle = (id: string) => setSelected((s) => { const n = new Set(s); if (n.has(id)) n.delete(id); else n.add(id); return n })
  const allOn = lessons.length > 0 && lessons.every((l) => selected.has(l.id))
  const chosen = lessons.filter((l) => selected.has(l.id))
  const toMake = chosen.filter((l) => !saved.has(l.id))
  const readyChosen = chosen.filter((l) => saved.has(l.id))
  const readyInUnit = lessons.filter((l) => saved.has(l.id))
  const doneCount = queue.filter((q) => q.status === 'done' || q.status === 'skip').length

  const run = async (mode: Mode) => {
    if (!chosen.length) return
    stop.current = false
    setRunning(mode)
    setError(null)
    const q: QItem[] = chosen.map((l) => ({ id: l.id, status: saved.has(l.id) ? 'skip' : 'wait' }))
    setQueue(q)
    const set = (id: string, patch: Partial<QItem>) => setQueue((old) => old.map((x) => (x.id === id ? { ...x, ...patch } : x)))
    for (const item of q) {
      if (item.status === 'skip') continue
      if (stop.current) { set(item.id, { status: 'error', msg: 'Зогсоосон' }); continue }
      set(item.id, { status: 'run' })
      try {
        const body = { lesson_id: item.id, minutes: prefs.minutes, methods: prefs.methods, note }
        const r = mode === 'ai' ? await api.lessonGenerate(session, body) : await api.lessonTemplate(session, body)
        const s = await api.lessonSave(session, item.id, r.plan)
        onSaved(item.id, s.updated_at)
        set(item.id, { status: 'done' })
      } catch (e) {
        set(item.id, { status: 'error', msg: e instanceof Error ? e.message : 'Алдаа' })
      }
    }
    setRunning(null)
  }

  const downloadAll = async (ids: string[]) => {
    if (!ids.length) return
    setDownloading(true)
    setError(null)
    try {
      const { blob, filename } = await api.lessonDocxBatch(session, { lesson_ids: ids, approver: prefs.approver, teacher: prefs.teacher, class_name: '' })
      saveBlob(blob, filename)
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    } finally {
      setDownloading(false)
    }
  }
  const dlIds = (readyChosen.length ? readyChosen : readyInUnit).map((l) => l.id)

  return (
    <div className="page page--wide lp">
      <header className="page__head row-between">
        <div>
          <h1>Ээлжит хичээлийн төлөвлөгөө</h1>
          <p className="muted small">Нэгжээс хичээлүүдээ сонгоод нэг дор гаргаж, дараа нь нэг нэгээр нь харж засна.</p>
        </div>
      </header>
      {error && <div className="notice notice--error">{error}</div>}
      {!cat && !error && <p className="muted small">Жилийн төлөвлөлтийг ачаалж байна…</p>}

      {cat && (
        <div className="lp-grid">
          <section className="card lp-list" aria-label="Хичээлүүд">
            <label className="field">
              <span>Нэгж хичээл</span>
              <select value={unitId} onChange={(e) => setUnitId(e.target.value)}>
                {cat.units.map((u) => (
                  <option key={u.id} value={u.id}>{`${u.term} · ${u.name} (${u.hours} цаг)`}</option>
                ))}
              </select>
            </label>
            <div className="row-between lp-list__bar">
              <span className="muted small">{lessons.length} хичээл · {readyInUnit.length} бэлэн</span>
              <button type="button" className="link-btn" onClick={() => setSelected(allOn ? new Set() : new Set(lessons.map((l) => l.id)))}>
                {allOn ? 'Сонголт арилгах' : 'Бүгдийг сонгох'}
              </button>
            </div>
            <ul className="lp-lessons">
              {lessons.map((l) => (
                <LessonRow key={l.id} l={l} on={selected.has(l.id)} ready={saved.has(l.id)} thisWeek={l.week === week}
                  status={queue.find((q) => q.id === l.id)?.status} onToggle={() => toggle(l.id)} onOpen={() => setEditId(l.id)} />
              ))}
            </ul>
          </section>

          <div className="lp-side">
            <section className="card form">
              <div className="row-between">
                <h2 className="lp-h2">{chosen.length ? `Сонгосон ${chosen.length} хичээлд нийтлэг` : 'Хичээлээ зүүн талаас сонгоно уу'}</h2>
                <label className="lp-min">
                  <span className="muted small">Хугацаа</span>
                  <select value={prefs.minutes} onChange={(e) => setPrefs({ minutes: Number(e.target.value) === 80 ? 80 : 40 })}>
                    <option value={40}>40 минут</option>
                    <option value={80}>80 минут</option>
                  </select>
                </label>
              </div>
              <div className="field">
                <span>Сургалт явуулах хэлбэр, арга зүй <span className="muted">(олныг сонгож болно)</span></span>
                <MethodPicker value={prefs.methods} suggested={suggested} all={methodsAll} onChange={(m) => setPrefs({ methods: m })} />
                {!prefs.methods.length && <small className="muted">Сонгохгүй бол хичээл бүрийн зорилтод тохирох аргыг автоматаар сонгоно.</small>}
              </div>
              <label className="field">
                <span>Нэмэлт хүсэлт (заавал биш)</span>
                <input value={note} onChange={(e) => setNote(e.target.value)} maxLength={500} placeholder="ж: Сурагчид бутархайг сул мэддэг, практик ажил оруулаарай" />
              </label>
              <div className="lp-actions">
                <button type="button" className="btn btn--primary" disabled={!toMake.length || !!running} onClick={() => void run('template')}>
                  {running === 'template' ? 'Гаргаж байна…' : `Загвараар гаргах${toMake.length ? ` (${toMake.length})` : ''}`}
                </button>
                <button type="button" className="btn" disabled={!toMake.length || !!running} onClick={() => void run('ai')}>
                  {running === 'ai' ? 'AI бэлтгэж байна…' : `AI-аар гаргах${toMake.length ? ` (${toMake.length})` : ''}`}
                </button>
              </div>
              <p className="muted small lp-explain">
                <strong>Загвараар</strong> — интернэтгүй ч секундэд гарна, удирдамжийн үйл ажиллагааг ашиглана, дэлгэрэнгүйг та нөхнө.{' '}
                <strong>AI-аар</strong> — интернэт хэрэгтэй, хичээл бүрт 20-40 сек, илүү дэлгэрэнгүй.
                {readyChosen.length > 0 && <> Сонгосноос {readyChosen.length} нь бэлэн тул алгасна.</>}
              </p>
            </section>

            {queue.length > 0 && (
              <section className="card lp-progress" aria-live="polite">
                <div className="row-between">
                  <strong>Явц {doneCount} / {queue.length}</strong>
                  {running && <button type="button" className="link-btn" onClick={() => { stop.current = true }}>Зогсоох</button>}
                </div>
                <div className="lp-bar"><div style={{ width: `${queue.length ? (doneCount / queue.length) * 100 : 0}%` }} /></div>
                <ul className="lp-queue">
                  {queue.map((q) => {
                    const l = lessons.find((x) => x.id === q.id)
                    return (
                      <li key={q.id}>
                        <span className={`lp-dot lp-dot--${q.status}`} aria-hidden="true" />
                        <span className="lp-queue__name">{l ? `${l.code ?? ''} ${l.objective}` : q.id}</span>
                        <span className="muted small">
                          {q.status === 'run' ? 'гаргаж байна…' : q.status === 'wait' ? 'хүлээж байна' : q.status === 'skip' ? 'бэлэн байсан' : q.status === 'error' ? q.msg : 'бэлэн'}
                        </span>
                        {(q.status === 'done' || q.status === 'skip') && (
                          <button type="button" className="link-btn" onClick={() => setEditId(q.id)}>Харах, засах</button>
                        )}
                      </li>
                    )
                  })}
                </ul>
              </section>
            )}

            <section className="card form">
              <h2 className="lp-h2">Word татах</h2>
              <div className="form-row">
                <label className="field field--grow">
                  <span>Батлах сургалтын менежер</span>
                  <input value={prefs.approver} onChange={(e) => setPrefs({ approver: e.target.value })} maxLength={80} placeholder="ж: Э.Батчимэг" />
                </label>
                <label className="field field--grow">
                  <span>Багш</span>
                  <input value={prefs.teacher} onChange={(e) => setPrefs({ teacher: e.target.value })} maxLength={80} />
                </label>
              </div>
              <div className="btn-row">
                <button type="button" className="btn btn--primary" disabled={!dlIds.length || downloading} onClick={() => void downloadAll(dlIds)}>
                  {downloading ? 'Бэлтгэж байна…' : dlIds.length ? `${dlIds.length} хичээлийг нэг Word-оор татах` : 'Бэлэн хичээл алга'}
                </button>
              </div>
              <p className="muted small">
                {readyChosen.length ? 'Сонгосон бэлэн хичээлүүд' : 'Энэ нэгжийн бүх бэлэн хичээл'} нэг файлд орж, хичээл бүр шинэ хуудаснаас эхэлнэ.
              </p>
            </section>
            <p className="muted small">Эх сурвалж: {cat.source.year_plan}; {cat.source.guide}; {cat.source.textbook}. AI руу сурагчийн мэдээлэл илгээхгүй.</p>
          </div>
        </div>
      )}
    </div>
  )
}

function LessonRow({ l, on, ready, thisWeek, status, onToggle, onOpen }: {
  l: LessonItem; on: boolean; ready: boolean; thisWeek: boolean; status?: QStatus; onToggle: () => void; onOpen: () => void
}) {
  return (
    <li className={`lp-row${on ? ' is-on' : ''}${thisWeek ? ' is-week' : ''}`}>
      <label className="lp-row__check">
        <input type="checkbox" checked={on} onChange={onToggle} aria-label={`${l.no}-р хичээл сонгох`} />
        <span className="lp-row__no">{l.no}</span>
        <span className="lp-row__text">
          <span className="lp-row__code">{l.code ?? ''}</span> {l.objective}
          <span className="lp-row__meta">
            {l.textbook_pages.length > 0 && <span>СБ х.{l.textbook_pages.join(', ')}</span>}
            {l.week ? <span>{l.week}-р 7 хоног</span> : null}
          </span>
        </span>
      </label>
      <span className="lp-row__tags">
        {status === 'run' && <span className="tag tag--brass">Гаргаж байна</span>}
        {thisWeek && <span className="tag tag--academy">Энэ 7 хоног</span>}
        {ready && <span className="tag tag--ok">Бэлэн</span>}
        <button type="button" className="link-btn" onClick={onOpen}>{ready ? 'Засах' : 'Нээх'}</button>
      </span>
    </li>
  )
}
