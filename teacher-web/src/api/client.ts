// Backend-tei harilcah heseg. Token-iig zuvhun sessionStorage-d hadgalna (tab haahad ustana).
import type {
  AiReport,
  Assignment,
  AssignmentDetail,
  AssignmentInput,
  AssignmentQuestion,
  ClassroomResponse,
  CurriculumSubject,
  Dashboard,
  Grading,
  GenerateInput,
  Group,
  Period,
  StudentDetail,
  Submission,
} from './types'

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

const cls = (s: Session) => `/teacher/classes/${enc(s.classCode)}`
const json = (method: string, body?: unknown): RequestInit => ({ method, body: body === undefined ? undefined : JSON.stringify(body) })

export const api = {
  classroom: (s: Session) => call<ClassroomResponse>(`/teacher/classes/${enc(s.classCode)}/classroom`, s),
  student: (s: Session, studentCode: string, period: Period = 'all') =>
    call<StudentDetail>(`/teacher/classes/${enc(s.classCode)}/students/${enc(studentCode)}?period=${period}`, s),
  curriculum: (s: Session) => call<CurriculumSubject[]>(`${cls(s)}/curriculum`, s),
  groups: (s: Session) => call<Group[]>(`${cls(s)}/groups`, s),
  createGroup: (s: Session, name: string, members: string[]) => call<Group>(`${cls(s)}/groups`, s, json('POST', { name, members })),
  deleteGroup: (s: Session, id: string) => call<{ ok: boolean }>(`${cls(s)}/groups/${enc(id)}`, s, json('DELETE')),
  assignments: (s: Session) => call<Assignment[]>(`${cls(s)}/assignments`, s),
  assignment: (s: Session, id: string) => call<AssignmentDetail>(`${cls(s)}/assignments/${enc(id)}`, s),
  createAssignment: (s: Session, a: AssignmentInput) => call<Assignment>(`${cls(s)}/assignments`, s, json('POST', a)),
  updateAssignment: (s: Session, id: string, a: AssignmentInput) => call<Assignment>(`${cls(s)}/assignments/${enc(id)}`, s, json('PUT', a)),
  publishAssignment: (s: Session, id: string) => call<Assignment>(`${cls(s)}/assignments/${enc(id)}/publish`, s, json('POST', { approved: true })),
  archiveAssignment: (s: Session, id: string) => call<Assignment>(`${cls(s)}/assignments/${enc(id)}/archive`, s, json('POST')),
  deleteAssignment: (s: Session, id: string) => call<{ ok: boolean }>(`${cls(s)}/assignments/${enc(id)}`, s, json('DELETE')),
  review: (s: Session, id: string, student: string, scores: (number | null)[]) =>
    call<Submission>(`${cls(s)}/assignments/${enc(id)}/submissions/${enc(student)}/review`, s, json('POST', { scores })),
  generate: (s: Session, g: GenerateInput) => call<{ questions: AssignmentQuestion[] }>(`${cls(s)}/assignments/generate`, s, json('POST', g)),
  dashboard: (s: Session, period: Period) => call<Dashboard>(`${cls(s)}/dashboard?period=${period}`, s),
  setGrading: (s: Session, g: { enabled: boolean; weight: number; target: number; approved: boolean }) => call<Grading>(`${cls(s)}/grading`, s, json('PUT', g)),
  aiReports: (s: Session) => call<AiReport[]>(`${cls(s)}/ai/reports`, s),
  aiReport: (s: Session, id: string) => call<AiReport>(`${cls(s)}/ai/reports/${enc(id)}`, s),
  aiMakeReport: (s: Session, period: Period, kind: 'weekly' | 'manual') => call<AiReport>(`${cls(s)}/ai/report`, s, json('POST', { period, kind })),
  aiAsk: (s: Session, question: string, period: Period, history: { role: 'teacher' | 'assistant'; text: string }[]) =>
    call<{ answer: string; redacted: boolean }>(`${cls(s)}/ai/ask`, s, json('POST', { question, period, history })),
}
