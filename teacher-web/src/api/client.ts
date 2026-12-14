// Backend-tei harilcah heseg. Token-iig zuvhun sessionStorage-d hadgalna (tab haahad ustana).
import type { ClassroomResponse, Period, StudentDetail } from './types'

export const API_URL: string = import.meta.env.VITE_API_URL || 'http://127.0.0.1:8000'

export class ApiError extends Error {
  constructor(message: string, readonly status: number) {
    super(message)
  }
}

export interface Session {
  classCode: string
  token: string
}

async function call<T>(path: string, session?: Session, init: RequestInit = {}): Promise<T> {
  let res: Response
  try {
    res = await fetch(API_URL + path, {
      ...init,
      headers: {
        'Content-Type': 'application/json',
        ...(session ? { Authorization: `Bearer ${session.token}` } : {}),
      },
    })
  } catch {
    throw new ApiError('Сервертэй холбогдож чадсангүй. Интернэт болон backend ажиллаж байгааг шалгана уу.', 0)
  }
  const data: unknown = await res.json().catch(() => ({}))
  if (!res.ok) {
    const detail = typeof data === 'object' && data && 'detail' in data ? String((data as { detail: unknown }).detail) : ''
    throw new ApiError(detail || `Серверийн алдаа (${res.status})`, res.status)
  }
  return data as T
}

const enc = encodeURIComponent

export const api = {
  classroom: (s: Session) => call<ClassroomResponse>(`/teacher/classes/${enc(s.classCode)}/classroom`, s),
  student: (s: Session, studentCode: string, period: Period = 'all') =>
    call<StudentDetail>(`/teacher/classes/${enc(s.classCode)}/students/${enc(studentCode)}?period=${period}`, s),
}
