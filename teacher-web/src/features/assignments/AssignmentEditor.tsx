// Daalgavar uusgeh / zasah. AI-aar uusgesen asuult tuuniig bagsh shalgaj zassny daraa l hadgalagdana,
// tarahaas umnu "shalgasan" gej zaaval batalna.
import { useMemo, useState } from 'react'
import { api, type Session } from '../../api/client'
import type { Assignment, AssignmentInput, AssignmentKind, AssignmentQuestion, ClassroomStudent, CurriculumSubject, GenerateInput, Group, TargetKind, TextbookSource } from '../../api/types'
import { DeadlineInput } from './DeadlineInput'
import { KIND_LABEL, targetText } from './labels'

interface Props {
  session: Session
  students: ClassroomStudent[]
  groups: Group[]
  curriculum: CurriculumSubject[]
  initial: Assignment | null
  initialTargets: string[] | null
  onGroupsChanged: (g: Group[]) => void
  onDone: (id: string | null, published: boolean) => void
  onCancel: () => void
}

const EMPTY_Q: AssignmentQuestion = { text: '', answer: '', score: 1, options: [] }

function toLocalInput(ts: number | null): string {
  if (!ts) return ''
  const d = new Date(ts * 1000)
  const p = (n: number) => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}T${p(d.getHours())}:${p(d.getMinutes())}`
}

export function AssignmentEditor({ session, students, groups, curriculum, initial, initialTargets, onGroupsChanged, onDone, onCancel }: Props) {
  const [kind, setKind] = useState<AssignmentKind>(initial?.kind ?? 'game_level')
  const [title, setTitle] = useState(initial?.title ?? '')
  const [instructions, setInstructions] = useState(initial?.instructions ?? '')
  const [subject, setSubject] = useState<string>(initial?.subject ?? curriculum[0]?.subject ?? 'physics')
  const [level, setLevel] = useState<string>(initial?.chapter ? `${initial.chapter}.${initial.room}` : '')
  const [questions, setQuestions] = useState<AssignmentQuestion[]>(initial?.questions?.length ? initial.questions : [{ ...EMPTY_Q }])
  const [source, setSource] = useState<'teacher' | 'ai'>(initial?.source ?? 'teacher')
  const [deadline, setDeadline] = useState(toLocalInput(initial?.deadline ?? null))
  const [targetKind, setTargetKind] = useState<TargetKind>(initial?.target_kind ?? (initialTargets?.length ? 'students' : 'class'))
  const [targetIds, setTargetIds] = useState<string[]>(initial?.target_ids ?? initialTargets ?? [])
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [confirm, setConfirm] = useState<Assignment | null>(null)
  const [checked, setChecked] = useState(false)
  const [gen, setGen] = useState<GenerateInput>({ subject: 'physics', topic: '', difficulty: 'medium', count: 3, question_type: 'short_answer' })
  const [genBusy, setGenBusy] = useState(false)
  // RAG: AI-d ogson suragh bichgiin huudsuud (bagsh shalgahad)
  const [genSources, setGenSources] = useState<TextbookSource[]>([])
  const [newGroup, setNewGroup] = useState('')

  const sub = curriculum.find((s) => s.subject === subject)
  const levels = useMemo(
    () => sub?.chapters.flatMap((c) => c.rooms.map((r) => ({ key: `${c.chapter}.${r.room}`, label: `${c.chapter}.${r.room} · ${r.title}`, chapter: c.name, ...r }))) ?? [],
    [sub],
  )
  const lv = levels.find((l) => l.key === level)

  const input = (): AssignmentInput => {
    const [ch, rm] = level.split('.').map(Number)
    return {
      kind,
      title: title.trim() || (kind === 'game_level' && lv ? lv.title : ''),
      instructions,
      subject: kind === 'game_level' ? subject : null,
      chapter: kind === 'game_level' ? ch ?? null : null,
      room: kind === 'game_level' ? rm ?? null : null,
      questions: kind === 'custom' ? questions.map((q) => ({ ...q, options: q.options.filter((o) => o.trim()) })) : [],
      deadline: deadline ? new Date(deadline).getTime() / 1000 : null,
      target_kind: targetKind,
      target_ids: targetKind === 'class' ? [] : targetIds,
      source: kind === 'custom' ? source : 'teacher',
    }
  }

  const localError = (): string | null => {
    const a = input()
    if (!a.title) return 'Гарчиг оруулна уу.'
    if (kind === 'game_level' && !lv) return 'Тоглоомын түвшин сонгоно уу.'
    if (kind === 'custom') {
      if (!a.questions.length) return 'Дор хаяж нэг асуулт нэмнэ үү.'
      for (const [i, q] of a.questions.entries()) {
        if (!q.text.trim()) return `${i + 1}-р асуултын текст хоосон байна.`
        if (q.options.length && q.answer && !q.options.includes(q.answer)) return `${i + 1}-р асуултын зөв хариулт сонголтуудын дотор байх ёстой.`
      }
    }
    if (a.target_kind !== 'class' && !a.target_ids.length) return 'Хэнд өгөхөө сонгоно уу.'
    if (a.deadline && a.deadline < Date.now() / 1000) return 'Хугацаа өнгөрсөн огноо байна.'
    return null
  }

  const save = async (thenPublish: boolean) => {
    const le = localError()
    if (le) return setError(le)
    setBusy(true)
    setError(null)
    try {
      const saved = initial ? await api.updateAssignment(session, initial.assignment_id, input()) : await api.createAssignment(session, input())
      if (thenPublish) {
        setConfirm({ ...saved, target_count: 0, done_count: 0, completion: null, overdue: false } as Assignment)
        setChecked(false)
      } else onDone(saved.assignment_id, false)
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа гарлаа')
    } finally {
      setBusy(false)
    }
  }

  const publish = async () => {
    if (!confirm || !checked) return
    setBusy(true)
    try {
      await api.publishAssignment(session, confirm.assignment_id)
      onDone(confirm.assignment_id, true)
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа гарлаа')
      setConfirm(null)
    } finally {
      setBusy(false)
    }
  }

  const generate = async () => {
    if (gen.topic.trim().length < 2) return setError('AI-д сэдвээ бичнэ үү.')
    setGenBusy(true)
    setError(null)
    try {
      const r = await api.generate(session, { ...gen, topic: gen.topic.trim() })
      setQuestions(r.questions)
      setGenSources(r.sources ?? [])
      setSource('ai')
      setKind('custom')
      if (!title.trim()) setTitle(gen.topic.trim())
    } catch (e) {
      setError(e instanceof Error ? e.message : 'AI алдаа')
    } finally {
      setGenBusy(false)
    }
  }

  const setQ = (i: number, p: Partial<AssignmentQuestion>) => setQuestions((qs) => qs.map((q, k) => (k === i ? { ...q, ...p } : q)))
  const toggleId = (id: string) => setTargetIds((ids) => (ids.includes(id) ? ids.filter((x) => x !== id) : [...ids, id]))

  const addGroup = async () => {
    if (!newGroup.trim() || targetIds.length === 0) return setError('Бүлгийн нэр болон гишүүдийг (доороос) сонгоно уу.')
    try {
      const g = await api.createGroup(session, newGroup.trim(), targetIds.filter((id) => students.some((s) => s.student_code === id)))
      onGroupsChanged([...groups, g])
      setTargetKind('group')
      setTargetIds([g.group_id])
      setNewGroup('')
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Алдаа')
    }
  }

  return (
    <div className="page page--wide">
      <button type="button" className="btn btn--ghost back" onClick={onCancel}>← Даалгаврууд</button>
      <header className="page__head">
        <h1>{initial ? 'Даалгавар засах' : 'Шинэ даалгавар'}</h1>
      </header>

      <section className="card form">
        <h3>Төрөл</h3>
        <div className="segmented" role="radiogroup">
          {(['game_level', 'custom'] as const).map((k) => (
            <button key={k} type="button" role="radio" aria-checked={kind === k} className={kind === k ? 'is-active' : ''} onClick={() => setKind(k)}>
              {KIND_LABEL[k]}
            </button>
          ))}
        </div>
        <label className="field">
          <span>Гарчиг</span>
          <input value={title} onChange={(e) => setTitle(e.target.value)} maxLength={120} placeholder={kind === 'game_level' ? 'Хоосон бол түвшний нэрийг авна' : 'ж: Хурдны бодлого'} />
        </label>
        <label className="field">
          <span>Заавар</span>
          <textarea value={instructions} onChange={(e) => setInstructions(e.target.value)} maxLength={2000} rows={3} placeholder="Сурагчид харагдах тайлбар" />
        </label>
      </section>

      {kind === 'game_level' ? (
        <section className="card form">
          <h3>Тоглоомын түвшин</h3>
          <div className="form-row">
            <label className="field">
              <span>Хичээл</span>
              <select value={subject} onChange={(e) => { setSubject(e.target.value); setLevel('') }}>
                {curriculum.map((s) => <option key={s.subject} value={s.subject}>{s.name}</option>)}
              </select>
            </label>
            <label className="field field--grow">
              <span>Түвшин (өрөө)</span>
              <select value={level} onChange={(e) => setLevel(e.target.value)}>
                <option value="">— сонгох —</option>
                {sub?.chapters.map((c) => (
                  <optgroup key={c.chapter} label={`${c.chapter}-р бүлэг · ${c.name}`}>
                    {c.rooms.map((r) => <option key={r.room} value={`${c.chapter}.${r.room}`}>{`${c.chapter}.${r.room} · ${r.title}`}</option>)}
                  </optgroup>
                ))}
              </select>
            </label>
          </div>
          {lv && (
            <p className="muted small">
              {lv.topic ?? ''} {lv.completion_detectable ? '· Сурагч өрөөний сүүлийн асуултыг зөв хариулахад "Дуусгасан" болно.' : '· Энэ төрлийн өрөөнд дууссаныг тодорхойлох боломжгүй тул дасгал хийсэн бол "Хийсэн" гэж тооцно.'}
            </p>
          )}
        </section>
      ) : (
        <>
          <section className="card form ai-box">
            <h3>AI-аар асуулт үүсгэх (ноорог)</h3>
            <div className="form-row">
              <label className="field">
                <span>Хичээл</span>
                <select value={gen.subject} onChange={(e) => setGen({ ...gen, subject: e.target.value as GenerateInput['subject'] })}>
                  <option value="physics">Физик</option>
                  <option value="math">Математик</option>
                </select>
              </label>
              <label className="field field--grow">
                <span>Сэдэв</span>
                <input value={gen.topic} onChange={(e) => setGen({ ...gen, topic: e.target.value })} placeholder="ж: Жигд хөдөлгөөний хурд" maxLength={200} />
              </label>
            </div>
            <div className="form-row">
              <label className="field">
                <span>Түвшин</span>
                <select value={gen.difficulty} onChange={(e) => setGen({ ...gen, difficulty: e.target.value as GenerateInput['difficulty'] })}>
                  <option value="easy">Хөнгөн</option>
                  <option value="medium">Дунд</option>
                  <option value="hard">Хүнд</option>
                </select>
              </label>
              <label className="field">
                <span>Асуултын тоо</span>
                <input type="number" min={1} max={10} value={gen.count} onChange={(e) => setGen({ ...gen, count: Math.min(10, Math.max(1, Number(e.target.value) || 1)) })} />
              </label>
              <label className="field">
                <span>Төрөл</span>
                <select value={gen.question_type} onChange={(e) => setGen({ ...gen, question_type: e.target.value as GenerateInput['question_type'] })}>
                  <option value="short_answer">Богино хариулт</option>
                  <option value="multiple_choice">Сонголттой</option>
                </select>
              </label>
              <button type="button" className="btn btn--ghost align-end" onClick={generate} disabled={genBusy}>{genBusy ? 'Үүсгэж байна…' : 'Ноорог үүсгэх'}</button>
            </div>
            <p className="muted small">Зөвхөн хичээл, сэдэв, түвшин AI руу очно. Сурагчийн мэдээлэл илгээхгүй. AI сурах бичгийн холбогдох хуудсанд тулгуурлан үүсгэнэ. Үүссэн асуултыг доор шалгаж засна.</p>
            {source === 'ai' && genSources.length > 0 && (
              <p className="small">
                <strong>Сурах бичгийн эх сурвалж:</strong>{' '}
                {genSources.map((x) => `${x.book}, х.${x.page}`).join(' · ')}
              </p>
            )}
          </section>

          <section className="card form">
            <div className="row-between">
              <h3>Асуултууд {source === 'ai' && <span className="tag tag--brass">AI ноорог — шалгана уу</span>}</h3>
              <span className="muted small">Нийт оноо: {questions.reduce((a, q) => a + (Number(q.score) || 0), 0)}</span>
            </div>
            {questions.map((q, i) => (
              <div key={i} className="q-edit">
                <div className="row-between">
                  <strong>{i + 1}-р асуулт</strong>
                  <button type="button" className="btn btn--ghost btn--sm" onClick={() => setQuestions((qs) => qs.filter((_, k) => k !== i))} disabled={questions.length === 1}>Хасах</button>
                </div>
                <label className="field">
                  <span>Асуулт</span>
                  <textarea rows={2} value={q.text} onChange={(e) => setQ(i, { text: e.target.value })} maxLength={1000} />
                </label>
                {q.options.length > 0 && (
                  <div className="field">
                    <span>Сонголтууд</span>
                    {q.options.map((o, k) => (
                      <div key={k} className="opt-row">
                        <input value={o} onChange={(e) => setQ(i, { options: q.options.map((x, j) => (j === k ? e.target.value : x)), answer: q.answer === o ? e.target.value : q.answer })} />
                        <label className="check small"><input type="radio" name={`ans-${i}`} checked={q.answer === o && o !== ''} onChange={() => setQ(i, { answer: o })} /> зөв</label>
                      </div>
                    ))}
                  </div>
                )}
                <div className="form-row">
                  {q.options.length === 0 && (
                    <label className="field field--grow">
                      <span>Зөв хариулт</span>
                      <input value={q.answer} onChange={(e) => setQ(i, { answer: e.target.value })} placeholder="Хоосон бол багш гараар шалгана" maxLength={300} />
                    </label>
                  )}
                  <label className="field field--sm">
                    <span>Оноо</span>
                    <input type="number" min={0} max={100} value={q.score} onChange={(e) => setQ(i, { score: Math.max(0, Number(e.target.value) || 0) })} />
                  </label>
                  <button type="button" className="btn btn--ghost btn--sm align-end" onClick={() => setQ(i, q.options.length ? { options: [] } : { options: ['', '', '', ''], answer: '' })}>
                    {q.options.length ? 'Сонголтгүй болгох' : 'Сонголттой болгох'}
                  </button>
                </div>
              </div>
            ))}
            <button type="button" className="btn btn--ghost" onClick={() => setQuestions((qs) => [...qs, { ...EMPTY_Q }])} disabled={questions.length >= 30}>+ Асуулт нэмэх</button>
            <p className="muted small">Хариулт таарвал автоматаар бүтэн оноо авна. Таараагүй хариултыг "Шалгах шаардлагатай" болгож багш гараар дүгнэнэ.</p>
          </section>
        </>
      )}

      <section className="card form">
        <h3>Хэнд өгөх</h3>
        <div className="segmented" role="radiogroup">
          {([['class', 'Бүх анги'], ['students', 'Сонгосон сурагч'], ['group', 'Бүлэг']] as const).map(([k, l]) => (
            <button key={k} type="button" role="radio" aria-checked={targetKind === k} className={targetKind === k ? 'is-active' : ''} onClick={() => { setTargetKind(k); if (k !== targetKind) setTargetIds(k === 'students' ? targetIds.filter((id) => students.some((s) => s.student_code === id)) : []) }}>
              {l}
            </button>
          ))}
        </div>
        {targetKind === 'students' && (
          <>
            <div className="pick-grid">
              {students.map((s) => (
                <label key={s.student_code} className={`pick${targetIds.includes(s.student_code) ? ' is-on' : ''}`}>
                  <input type="checkbox" checked={targetIds.includes(s.student_code)} onChange={() => toggleId(s.student_code)} /> {s.nickname || s.student_code}
                </label>
              ))}
            </div>
            <div className="form-row">
              <label className="field field--grow">
                <span>Сонгосныг бүлэг болгон хадгалах (заавал биш)</span>
                <input value={newGroup} onChange={(e) => setNewGroup(e.target.value)} placeholder="ж: Нэмэлт дасгал хэрэгтэй" maxLength={60} />
              </label>
              <button type="button" className="btn btn--ghost align-end" onClick={addGroup} disabled={!newGroup.trim() || !targetIds.length}>Бүлэг үүсгэх</button>
            </div>
          </>
        )}
        {targetKind === 'group' && (groups.length === 0 ? (
          <p className="muted small">Бүлэг алга. "Сонгосон сурагч" хэсгээс сурагч сонгоод бүлэг үүсгэнэ үү.</p>
        ) : (
          <div className="pick-grid">
            {groups.map((g) => (
              <label key={g.group_id} className={`pick${targetIds.includes(g.group_id) ? ' is-on' : ''}`}>
                <input type="checkbox" checked={targetIds.includes(g.group_id)} onChange={() => toggleId(g.group_id)} /> {g.name} <span className="muted small">({g.members.length})</span>
              </label>
            ))}
          </div>
        ))}
        {/* label dotor label baij bolohgui tul div */}
        <div className="field" role="group" aria-label="Хугацаа">
          <span>Хугацаа (заавал биш)</span>
          <DeadlineInput value={deadline} onChange={setDeadline} />
        </div>
      </section>

      {error && <div className="notice notice--error" role="alert">{error}</div>}
      <div className="form-actions">
        <button type="button" className="btn btn--ghost" onClick={onCancel}>Болих</button>
        <button type="button" className="btn btn--ghost" onClick={() => save(false)} disabled={busy}>Ноорог хадгалах</button>
        <button type="button" className="btn btn--primary" onClick={() => save(true)} disabled={busy}>Шалгаад илгээх…</button>
      </div>

      {confirm && (
        <div className="modal" role="dialog" aria-modal="true" aria-labelledby="confirm-title">
          <div className="modal__box card">
            <h2 id="confirm-title">Даалгавар илгээх</h2>
            <dl className="kv">
              <dt>Гарчиг</dt><dd>{confirm.title}</dd>
              <dt>Төрөл</dt><dd>{KIND_LABEL[confirm.kind]}{confirm.source === 'ai' ? ' (AI ноорог)' : ''}</dd>
              <dt>Хэнд</dt><dd>{targetText(confirm, students, groups)}</dd>
              <dt>Хугацаа</dt><dd>{confirm.deadline ? new Date(confirm.deadline * 1000).toLocaleString('mn-MN') : 'Хугацаагүй'}</dd>
              {confirm.kind === 'custom' && (<><dt>Асуулт</dt><dd>{confirm.questions.length} асуулт · {confirm.total_score} оноо</dd></>)}
            </dl>
            <label className="check">
              <input type="checkbox" checked={checked} onChange={(e) => setChecked(e.target.checked)} />
              {confirm.source === 'ai' ? 'AI үүсгэсэн асуулт, зөв хариулт бүрийг шалгаж баталсан' : 'Асуулт, зөв хариулт, хүлээн авагчийг шалгасан'}
            </label>
            <p className="muted small">Илгээсний дараа засах боломжгүй (архивлаж болно). Сурагчид тоглоомын "Даалгавар" хэсэгт харна.</p>
            <div className="form-actions">
              <button type="button" className="btn btn--ghost" onClick={() => onDone(confirm.assignment_id, false)}>Ноорогт үлдээх</button>
              <button type="button" className="btn btn--primary" onClick={publish} disabled={!checked || busy}>Илгээх</button>
            </div>
          </div>
        </div>
      )}
    </div>
  )
}
