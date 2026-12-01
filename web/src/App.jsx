import { useEffect, useState } from 'react'
import { createClass, getAiReport, getSummary } from './api.js'
import { demoSummary } from './demo.js'

// Багшийн хэсэг: нэвтрэх -> виртуал анги -> сурагч бүрийн дэлгэрэнгүй, AI тайлан.
// Дизайн нь "EduIsland 4 арал.html" prototype-ийн өнгө, фонт, картыг дагана.

const ACTIVITY = {
  green: { label: 'Дууссан / хэвийн', cls: 'green' },
  yellow: { label: 'Хийж байгаа', cls: 'yellow' },
  red: { label: 'Эхлээгүй / тусламж хүссэн', cls: 'red' },
}
const ML = { red: 'Тусламж хэрэгтэй', yellow: 'Дунд', green: 'Сайн', unknown: 'Өгөгдөл бага' }
const SUBJECT = { physics: 'Физик', math: 'Математик', chemistry: 'Хими', informatics: 'Мэдээлэл зүй' }

export default function App() {
  const [auth, setAuth] = useState(() => {
    try {
      return JSON.parse(sessionStorage.getItem('edu_auth')) || null
    } catch {
      return null
    }
  })
  const [demo, setDemo] = useState(false)

  const logout = () => {
    sessionStorage.removeItem('edu_auth')
    setAuth(null)
    setDemo(false)
  }

  if (demo) return <Dashboard demo onLogout={logout} />
  if (!auth) return <Login onLogin={(a) => { sessionStorage.setItem('edu_auth', JSON.stringify(a)); setAuth(a) }} onDemo={() => setDemo(true)} />
  return <Dashboard auth={auth} onLogout={logout} />
}

function Login({ onLogin, onDemo }) {
  const [tab, setTab] = useState('login')
  const [code, setCode] = useState('')
  const [token, setToken] = useState('')
  const [form, setForm] = useState({ school: '', name: '8А', student_count: 30 })
  const [created, setCreated] = useState(null)
  const [err, setErr] = useState('')
  const [busy, setBusy] = useState(false)

  const submit = async (e) => {
    e.preventDefault()
    setErr('')
    setBusy(true)
    try {
      await getSummary(code.trim().toUpperCase(), token.trim())
      onLogin({ code: code.trim().toUpperCase(), token: token.trim() })
    } catch (e2) {
      setErr(e2.message)
    } finally {
      setBusy(false)
    }
  }

  const create = async (e) => {
    e.preventDefault()
    setErr('')
    setBusy(true)
    try {
      setCreated(await createClass({ ...form, grade: 8, student_count: Number(form.student_count) }))
    } catch (e2) {
      setErr(e2.message)
    } finally {
      setBusy(false)
    }
  }

  return (
    <div className="login">
      <div className="card login-card">
        <h1>EduIsland</h1>
        <p className="quiet">Багшийн хэсэг · ангийнхаа явцыг хар</p>
        <div className="tabs">
          <button className={tab === 'login' ? 'on' : ''} onClick={() => setTab('login')}>Нэвтрэх</button>
          <button className={tab === 'new' ? 'on' : ''} onClick={() => setTab('new')}>Шинэ анги</button>
        </div>

        {tab === 'login' && (
          <form onSubmit={submit}>
            <label>Ангийн код<input value={code} onChange={(e) => setCode(e.target.value)} placeholder="8А-4821" required /></label>
            <label>Багшийн түлхүүр<input type="password" value={token} onChange={(e) => setToken(e.target.value)} required /></label>
            <button className="primary" disabled={busy}>{busy ? 'Шалгаж байна…' : 'Нэвтрэх'}</button>
          </form>
        )}

        {tab === 'new' && !created && (
          <form onSubmit={create}>
            <label>Сургууль<input value={form.school} onChange={(e) => setForm({ ...form, school: e.target.value })} placeholder="Сумын ЕБС" required /></label>
            <div className="row">
              <label>Анги<input value={form.name} onChange={(e) => setForm({ ...form, name: e.target.value })} required /></label>
              <label>Сурагчийн тоо<input type="number" min="1" max="60" value={form.student_count} onChange={(e) => setForm({ ...form, student_count: e.target.value })} /></label>
            </div>
            <button className="primary" disabled={busy}>Анги үүсгэх</button>
          </form>
        )}

        {created && (
          <div className="created">
            <p><b>Анги үүслээ.</b> Доорх хоёрыг хадгалаарай. Түлхүүрийг дахин харуулахгүй.</p>
            <div className="secret"><small>Ангийн код (сурагчдад өгнө)</small><b>{created.class_code}</b></div>
            <div className="secret"><small>Багшийн түлхүүр (зөвхөн танд)</small><b>{created.teacher_token}</b></div>
            <button className="primary" onClick={() => onLogin({ code: created.class_code, token: created.teacher_token })}>Ангийн самбар руу</button>
          </div>
        )}

        {err && <p className="err">{err}</p>}
        <button className="ghost" onClick={onDemo}>Туршилтын өгөгдлөөр үзэх</button>
      </div>
    </div>
  )
}

function Dashboard({ auth, demo, onLogout }) {
  const [data, setData] = useState(demo ? demoSummary() : null)
  const [err, setErr] = useState('')
  const [sel, setSel] = useState(null)
  const [report, setReport] = useState('')
  const [repBusy, setRepBusy] = useState(false)

  const load = async () => {
    if (demo) return
    try {
      setData(await getSummary(auth.code, auth.token))
      setErr('')
    } catch (e) {
      setErr(e.message)
    }
  }
  useEffect(() => {
    load()
    if (demo) return
    const t = setInterval(load, 30000) // 30 sekund tutam shinechilne
    return () => clearInterval(t)
  }, [])

  const aiReport = async () => {
    if (demo) {
      setReport('Туршилтын горимд AI тайлан гаргахгүй. Жинхэнэ анги дээр энэ товч ангийн статистикаас 5 өгүүлбэрийн дүгнэлт гаргана.')
      return
    }
    setRepBusy(true)
    try {
      setReport((await getAiReport(auth.code, auth.token)).report)
    } catch (e) {
      setReport(e.message)
    } finally {
      setRepBusy(false)
    }
  }

  if (!data) return <div className="login"><div className="card login-card">{err ? <p className="err">{err}</p> : 'Ачаалж байна…'}<button className="ghost" onClick={onLogout}>Гарах</button></div></div>

  const st = data.students
  const helps = st.flatMap((s) => s.help_requests.map((h) => ({ ...h, nickname: s.nickname })))
  const desks = [...st, ...Array(Math.max(0, data.class.student_count - st.length)).fill(null)]

  return (
    <div className="dash">
      <header className="top">
        <div className="ttl">
          <b>{data.class.name} анги · {data.class.school}</b>
          <span>Ангийн код: {data.class.class_code}{data.demo ? ' · туршилтын өгөгдөл' : ''}</span>
        </div>
        <div className="pills">
          <div className="pill"><b>{st.length}</b><small>бүртгэлтэй сурагч</small></div>
          <div className="pill warn"><b>{data.at_risk_count}</b><small>эрсдэлтэй</small></div>
          <div className="pill"><b>{helps.length}</b><small>тусламж хүссэн</small></div>
        </div>
        <button className="ghost small" onClick={onLogout}>Гарах</button>
      </header>
      {err && <p className="err">{err}</p>}

      <main className="grid">
        <section className="card">
          <div className="head">
            <h2>Виртуал анги</h2>
            <div className="legend">{Object.entries(ACTIVITY).map(([k, v]) => <span key={k}><i className={v.cls} />{v.label}</span>)}</div>
          </div>
          <div className="board">Самбар</div>
          <div className="desks">
            {desks.map((s, i) => s ? (
              <button key={s.student_code} className={`desk ${ACTIVITY[s.activity]?.cls} ${sel?.student_code === s.student_code ? 'sel' : ''}`} onClick={() => setSel(s)}>
                <span className="ava">{s.nickname.slice(0, 1)}</span>
                <b>{s.nickname}</b>
                <small>{s.attempts ? `${Math.round(s.first_try_acc * 100)}% зөв` : 'эхлээгүй'}</small>
                {s.at_risk && <em>эрсдэлтэй</em>}
                {s.help_requests.length > 0 && <em className="help">тусламж</em>}
              </button>
            ) : (
              <div key={'e' + i} className="desk empty"><small>сул ширээ</small></div>
            ))}
          </div>
        </section>

        <aside className="side">
          {sel && (
            <section className="card">
              <div className="head"><h2>{sel.nickname}</h2><button className="x" onClick={() => setSel(null)} aria-label="Хаах">×</button></div>
              <dl>
                <dt>Оролдлого</dt><dd>{sel.attempts}</dd>
                <dt>Анх удаа зөв</dt><dd>{Math.round(sel.first_try_acc * 100)}%</dd>
                <dt>Загварын таамаг (сүүлийн 20)</dt><dd>{Math.round(sel.p_last20 * 100)}%</dd>
                <dt>ML бүлэг</dt><dd><span className={`tag ${sel.ml_group}`}>{ML[sel.ml_group]}</span></dd>
              </dl>
              {sel.at_risk && <p className="note">Загвар энэ сурагчийн дараагийн бодлогуудыг 50%-иас бага магадлалтай зөв бодно гэж таамаглаж байна. Ганцаарчлан ярилцаарай.</p>}
              {sel.help_requests.map((h, i) => <p key={i} className="note gold">{SUBJECT[h.subject] || h.subject} · {h.chapter}-р бүлэг, өрөө {h.room} дээр тусламж хүссэн</p>)}
            </section>
          )}

          <section className="card">
            <h2>Ангийн сул сэдвүүд</h2>
            <Topics list={data.weak_topics} />
            <h2 className="mt">Сайн эзэмшсэн</h2>
            <Topics list={data.strong_topics} good />
          </section>

          <section className="card">
            <div className="head"><h2>AI дүгнэлт</h2><button className="primary small" onClick={aiReport} disabled={repBusy}>{repBusy ? 'Бичиж байна…' : 'Тайлан гаргах'}</button></div>
            <p className="quiet">{report || 'Ангийн статистикаас (нэргүйгээр) LLM дүгнэлт гаргана. Интернэт хэрэгтэй.'}</p>
          </section>

          <p className="quiet tiny">Загвар: {data.model}. Таамаг бол туслах мэдээлэл, дүн биш. Шийдвэрийг багш гаргана.</p>
        </aside>
      </main>
    </div>
  )
}

function Topics({ list, good }) {
  if (!list.length) return <p className="quiet">Өгөгдөл хангалтгүй (сэдэв бүрт 5+ оролдлого хэрэгтэй).</p>
  return (
    <ul className="topics">
      {list.map((t) => (
        <li key={t.skill_id}>
          <div><b>{t.skill_id}</b><small>{t.attempts} оролдлого</small></div>
          <div className="bar"><i className={good ? 'good' : ''} style={{ width: `${Math.round(t.first_try_acc * 100)}%` }} /></div>
          <span>{Math.round(t.first_try_acc * 100)}%</span>
        </li>
      ))}
    </ul>
  )
}
