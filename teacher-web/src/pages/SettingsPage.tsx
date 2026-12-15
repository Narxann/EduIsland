import { API_URL, type Session } from '../api/client'
import { EnrollmentPanel } from '../features/enrollment/EnrollmentPanel'
import { useSettings } from '../lib/settings'

export function SettingsPage({ onLogout, session }: { onLogout: () => void; session: Session | null }) {
  const { settings, update } = useSettings()
  return (
    <div className="page">
      <header className="page__head">
        <h1>Тохиргоо</h1>
      </header>
      <section className="card">
        <h3>Виртуал анги</h3>
        <label className="switch-row">
          <span>
            <strong>Багшийн дүрийг харуулах</strong>
            <small className="muted block">Ангийн урд, багшийн ширээний дэргэд зогсоно.</small>
          </span>
          <input type="checkbox" role="switch" checked={settings.showTeacher} onChange={(e) => update({ showTeacher: e.target.checked })} />
        </label>
        <label className="switch-row">
          <span>
            <strong>Дүрийн хөдөлгөөн</strong>
            <small className="muted block">Унтраавал сурагчид хөдөлгөөнгүй сууна (сул компьютерт хурдан).</small>
          </span>
          <input type="checkbox" role="switch" checked={settings.animateAvatars} onChange={(e) => update({ animateAvatars: e.target.checked })} />
        </label>
      </section>
      <section className="card">
        <h3>Холболт</h3>
        <dl className="kv">
          <dt>Backend</dt>
          <dd className="mono">{API_URL}</dd>
        </dl>
        <button type="button" className="btn btn--ghost" onClick={onLogout}>Ангиас гарах</button>
      </section>
      {session && <EnrollmentPanel session={session} />}
    </div>
  )
}
