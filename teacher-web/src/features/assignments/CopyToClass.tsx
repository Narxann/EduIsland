// Daalgavriig bagshiin uur angid NOORGOOR huulna (suragchid uur tul "buh angi"-d onoono).
// Huulsan noorgiig tuhain angid neej shalgaad ilgeene - avtomataar tarahgvi.
import { useState } from 'react'
import { api, type Session } from '../../api/client'
import type { AssignmentDetail, ClassInfo } from '../../api/types'

export function CopyToClass({ session, a, classes }: { session: Session; a: AssignmentDetail; classes: ClassInfo[] }) {
  const others = classes.filter((c) => c.class_code !== session.classCode)
  const [picked, setPicked] = useState<string[]>([])
  const [open, setOpen] = useState(false)
  const [busy, setBusy] = useState(false)
  const [msg, setMsg] = useState<{ ok: boolean; text: string } | null>(null)

  if (!others.length) return null

  const copy = async () => {
    setBusy(true)
    setMsg(null)
    const done: string[] = []
    try {
      for (const code of picked) {
        await api.createAssignment({ ...session, classCode: code }, {
          kind: a.kind, title: a.title, instructions: a.instructions, subject: a.subject, chapter: a.chapter, room: a.room,
          questions: a.questions, deadline: a.deadline, target_kind: 'class', target_ids: [], source: a.source,
        })
        done.push(others.find((c) => c.class_code === code)?.name ?? code)
      }
      setMsg({ ok: true, text: `${done.join(', ')} ангид ноорог болж хуулагдлаа. Тухайн ангид шилжиж шалгаад илгээнэ үү.` })
      setPicked([])
      setOpen(false)
    } catch (e) {
      setMsg({ ok: false, text: (done.length ? `${done.join(', ')} ангид хуулсан. ` : '') + (e instanceof Error ? e.message : 'Алдаа') })
    } finally {
      setBusy(false)
    }
  }

  return (
    <section className="card">
      <div className="row-between">
        <h3>Өөр ангид хуулах</h3>
        {!open && <button type="button" className="btn btn--ghost btn--sm" onClick={() => setOpen(true)}>Анги сонгох</button>}
      </div>
      {open && (
        <>
          <div className="chips">
            {others.map((c) => (
              <label key={c.class_code} className="check">
                <input type="checkbox" checked={picked.includes(c.class_code)}
                  onChange={(e) => setPicked((p) => (e.target.checked ? [...p, c.class_code] : p.filter((x) => x !== c.class_code)))} />
                {c.name} анги
              </label>
            ))}
          </div>
          <div className="btn-row">
            <button type="button" className="btn btn--primary btn--sm" disabled={!picked.length || busy} onClick={copy}>
              {busy ? 'Хуулж байна…' : `${picked.length || ''} ангид ноорог болгон хуулах`}
            </button>
            <button type="button" className="btn btn--ghost btn--sm" onClick={() => setOpen(false)}>Болих</button>
          </div>
          <p className="muted small">Бүх ангид (сурагчид нь өөр тул) ноорог болж очно. Тухайн ангид шалгаж байж илгээнэ.</p>
        </>
      )}
      {msg && <div className={`notice ${msg.ok ? '' : 'notice--error'}`}>{msg.text}</div>}
    </section>
  )
}
