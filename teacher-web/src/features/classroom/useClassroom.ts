import { useCallback, useEffect, useRef, useState } from 'react'
import { api, ApiError, type Session } from '../../api/client'
import type { ClassroomResponse, Period, StudentDetail } from '../../api/types'

export const POLL_MS = 15_000
export const DELAY_WARN_MS = 60_000

export type SyncState = 'loading' | 'ok' | 'delayed' | 'error'

export interface DataSource {
  kind: 'api' | 'fixture'
  session?: Session
  fixtureSize?: number
}

export interface ClassroomState {
  data: ClassroomResponse | null
  sync: SyncState
  lastSuccess: number | null      // ms
  error: string | null
  authFailed: boolean
  refresh: () => void
}

/** Angiin ugugdliig 15 sek tutamd shinechilne. Sinkiin tuluv (online tuluvtei holihgui) tusdaa. */
export function useClassroom(source: DataSource): ClassroomState {
  const [data, setData] = useState<ClassroomResponse | null>(null)
  const [lastSuccess, setLastSuccess] = useState<number | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [authFailed, setAuthFailed] = useState(false)
  const [now, setNow] = useState(() => Date.now())
  const inflight = useRef(false)

  const load = useCallback(async () => {
    if (inflight.current) return
    inflight.current = true
    try {
      let d: ClassroomResponse
      if (import.meta.env.DEV && source.kind === 'fixture') {
        const fx = await import('./fixtures')
        d = fx.makeFixtureClassroom(source.fixtureSize ?? 0)
      } else {
        d = await api.classroom(source.session as Session)
      }
      setData(d)
      setLastSuccess(Date.now())
      setError(null)
    } catch (e) {
      const msg = e instanceof Error ? e.message : 'Тодорхойгүй алдаа'
      setError(msg)
      if (e instanceof ApiError && e.status === 401) setAuthFailed(true)
    } finally {
      inflight.current = false
    }
  }, [source.kind, source.session, source.fixtureSize])

  useEffect(() => {
    void load()
    const id = window.setInterval(() => {
      if (document.visibilityState === 'visible') void load()
    }, POLL_MS)
    const onVis = () => document.visibilityState === 'visible' && void load()
    document.addEventListener('visibilitychange', onVis)
    return () => {
      window.clearInterval(id)
      document.removeEventListener('visibilitychange', onVis)
    }
  }, [load])

  useEffect(() => {
    const id = window.setInterval(() => setNow(Date.now()), 5_000)
    return () => window.clearInterval(id)
  }, [])

  let sync: SyncState
  if (lastSuccess == null) sync = error ? 'error' : 'loading'
  else if (now - lastSuccess > DELAY_WARN_MS) sync = 'delayed'
  else if (error) sync = 'delayed'
  else sync = 'ok'

  return { data, sync, lastSuccess, error, authFailed, refresh: () => void load() }
}

export function useStudentDetail(source: DataSource, studentCode: string | null, classroom: ClassroomResponse | null, period: Period = 'all') {
  const [detail, setDetail] = useState<StudentDetail | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [loading, setLoading] = useState(false)
  const lastSync = classroom?.server_time

  useEffect(() => {
    if (!studentCode) {
      setDetail(null)
      return
    }
    let alive = true
    setLoading(true)
    setError(null)
    const run = async () => {
      try {
        let d: StudentDetail
        if (import.meta.env.DEV && source.kind === 'fixture') {
          const s = classroom?.students.find((x) => x.student_code === studentCode)
          if (!s) throw new Error('Сурагч олдсонгүй')
          d = (await import('./fixtures')).makeFixtureStudent(s, period)
        } else {
          d = await api.student(source.session as Session, studentCode, period)
        }
        if (alive) setDetail(d)
      } catch (e) {
        if (alive) setError(e instanceof Error ? e.message : 'Тодорхойгүй алдаа')
      } finally {
        if (alive) setLoading(false)
      }
    }
    void run()
    return () => {
      alive = false
    }
    // angi shinechlegdeh burt delgerengui ch shinechlegdene
  }, [studentCode, source.kind, source.session, lastSync, period])

  return { detail: detail?.student_code === studentCode && detail.period.name === period ? detail : null, stale: detail?.student_code === studentCode ? detail : null, error, loading }
}
