import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import type { Period } from '../../api/types'
import { useSettings } from '../../lib/settings'
import { BoardCards } from './panel/BoardCards'
import { SelectionToolbar } from './panel/SelectionToolbar'
import { StudentPanel } from './panel/StudentPanel'
import type { RigApi } from './scene/CameraRig'
import { ClassroomScene } from './scene/ClassroomScene'
import { useClassroom, useStudentDetail, type DataSource } from './useClassroom'

const PANEL_W = 440

export function ClassroomPage({ source, onAuthFailed, onClassName, onAssign }: { source: DataSource; onAuthFailed: () => void; onClassName: (n: string) => void; onAssign: (codes: string[]) => void }) {
  const { data, sync, lastSuccess, error, authFailed, refresh } = useClassroom(source)
  const { settings } = useSettings()
  const [selected, setSelected] = useState<Set<string>>(() => new Set())
  const [focused, setFocused] = useState<string | null>(null)
  const [now, setNow] = useState(() => Date.now() / 1000)
  const rigApi = useRef<RigApi | null>(null)

  useEffect(() => {
    if (authFailed) onAuthFailed()
  }, [authFailed, onAuthFailed])
  useEffect(() => {
    const id = window.setInterval(() => setNow(Date.now() / 1000), 10_000)
    return () => window.clearInterval(id)
  }, [])

  useEffect(() => {
    if (data) onClassName(`${data.class.name} анги`)
  }, [data, onClassName])

  const students = useMemo(() => data?.students ?? [], [data])
  // angias garsan suragchiig songoltoos hasna
  useEffect(() => {
    const codes = new Set(students.map((s) => s.student_code))
    setSelected((prev) => {
      const next = new Set([...prev].filter((c) => codes.has(c)))
      return next.size === prev.size ? prev : next
    })
    setFocused((f) => (f && !codes.has(f) ? null : f))
  }, [students])

  const selRef = useRef(selected)
  selRef.current = selected
  // desk deer darahad songono, dahin darahad tsutsalna. Panel suuld songoson suragchiig haruulna.
  const toggle = useCallback((code: string) => {
    const next = new Set(selRef.current)
    if (next.has(code)) {
      next.delete(code)
      setFocused((f) => (f === code ? ([...next].pop() ?? null) : f))
    } else {
      next.add(code)
      setFocused(code)
    }
    setSelected(next)
  }, [])
  const clear = useCallback(() => {
    setSelected(new Set())
    setFocused(null)
  }, [])

  const focusedStudent = students.find((s) => s.student_code === focused) ?? null
  const [period, setPeriod] = useState<Period>('week')
  const { detail, stale, error: detailError, loading } = useStudentDetail(source, focused, data, period)

  return (
    <div className="classroom">
      <BoardCards data={data} sync={sync} lastSuccess={lastSuccess} error={error} onRefresh={refresh} />
      <div className={`classroom__stage${focusedStudent ? ' has-panel' : ''}`}>
        {data && students.length === 0 && (
          <div className="classroom__empty">
            <h2>Ангид сурагч алга</h2>
            <p>
              Сурагчид тоглоомд <span className="mono">{data.class.class_code}</span> ангийн кодоо оруулж, анхны дасгалаа синк хийхэд энд
              бүртгэлийн дарааллаар суудалд гарч ирнэ.
            </p>
          </div>
        )}
        {!data && sync === 'error' && (
          <div className="classroom__empty">
            <h2>Ангийн мэдээлэл ачаалагдсангүй</h2>
            <p>{error}</p>
            <button type="button" className="btn btn--primary" onClick={refresh}>Дахин оролдох</button>
          </div>
        )}
        {data && (
          <ClassroomScene
            students={students}
            classLabel={`${data.class.name} анги`}
            selected={selected}
            focused={focused}
            showTeacher={settings.showTeacher}
            animate={settings.animateAvatars}
            rightInset={focusedStudent ? PANEL_W + 24 : 0}
            bottomInset={72}
            onToggle={toggle}
            onEmpty={clear}
            rigApi={rigApi}
          />
        )}
        {!data && sync === 'loading' && <div className="classroom__loading">Анги ачаалж байна…</div>}
        {focusedStudent && (
          <StudentPanel
            key={focusedStudent.student_code}
            student={focusedStudent}
            detail={detail}
            stale={stale}
            period={period}
            onPeriod={setPeriod}
            loading={loading}
            error={detailError}
            now={now}
            onClose={() => setFocused(null)}
          />
        )}
        <SelectionToolbar
          count={selected.size}
          total={students.length}
          onClear={clear}
          onSelectAll={() => setSelected(new Set(students.map((s) => s.student_code)))}
          onFit={() => rigApi.current?.fit()}
          onAssign={source.kind === 'api' ? () => onAssign([...selected]) : null}
        />
      </div>
    </div>
  )
}
