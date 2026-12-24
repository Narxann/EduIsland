// Backend-tei harilcah heseg. Token-iig zuvhun sessionStorage-d hadgalna (tab haahad ustana).
import type {
  AdminClass,
  AdminTeacher,
  AiReport,
  ClassInfo,
  EnrollmentStatus,
  EnrollmentStudent,
  User,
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
  LessonCatalog,
  LessonPlan,
  Period,
  StudentDetail,
  Submission,
  TextbookSource,
} from './types'

// Backend-iin hayag: Vercel-iin Environment Variables -> VITE_API_URL (production: https://eduisland-api.onrender.com)
export const API_URL: string = import.meta.env.VITE_API_URL || 'http://127.0.0.1:8000'

/** Render-iin unegui server 15 min hereglegdeegui bol untdag (sereh ~1 min).
 * Web neegdmegts serveriig sereene: bagsh nevtreh hurtel ihenhdee bolchihno. */
export function warmUpApi(): void {
  fetch(API_URL + '/health').catch(() => undefined)
}

export class ApiError extends Error {
  constructor(message: string, readonly status: number) {
    super(message)
  }
}

export interface Session {
  classCode: string
  token: string
  /** account = bagshiin burtgeliin session, legacy = angiin kod + tulhuur */
  mode?: 'account' | 'legacy'
}

export interface Account {
  token: string
  user: User
  classes: ClassInfo[]
}

async function call<T>(path: string, session?: Pick<Session, 'token'>, init: RequestInit = {}): Promise<T> {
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

/** Word file tatah: JSON bish, blob butsaana */
async function downloadDocx(path: string, session: Pick<Session, 'token'>, body: unknown): Promise<{ blob: Blob; filename: string }> {
  let res: Response
  try {
    res = await fetch(API_URL + path, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${session.token}` },
      body: JSON.stringify(body),
    })
  } catch {
    throw new ApiError('Сервертэй холбогдож чадсангүй.', 0)
  }
  if (!res.ok) {
    const data: unknown = await res.json().catch(() => ({}))
    const detail = typeof data === 'object' && data && 'detail' in data ? String((data as { detail: unknown }).detail) : ''
    throw new ApiError(detail || `Серверийн алдаа (${res.status})`, res.status)
  }
  const m = /filename="([^"]+)"/.exec(res.headers.get('Content-Disposition') ?? '')
  return { blob: await res.blob(), filename: m?.[1] ?? 'eeljit_hicheel.docx' }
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
  generate: (s: Session, g: GenerateInput) => call<{ questions: AssignmentQuestion[]; sources?: TextbookSource[] }>(`${cls(s)}/assignments/generate`, s, json('POST', g)),
  dashboard: (s: Session, period: Period) => call<Dashboard>(`${cls(s)}/dashboard?period=${period}`, s),
  setGrading: (s: Session, g: { enabled: boolean; weight: number; target: number; approved: boolean }) => call<Grading>(`${cls(s)}/grading`, s, json('PUT', g)),
  aiReports: (s: Session) => call<AiReport[]>(`${cls(s)}/ai/reports`, s),
  aiReport: (s: Session, id: string) => call<AiReport>(`${cls(s)}/ai/reports/${enc(id)}`, s),
  aiMakeReport: (s: Session, period: Period, kind: 'weekly' | 'manual') => call<AiReport>(`${cls(s)}/ai/report`, s, json('POST', { period, kind })),
  aiAsk: (s: Session, question: string, period: Period, history: { role: 'teacher' | 'assistant'; text: string }[]) =>
    call<{ answer: string; redacted: boolean }>(`${cls(s)}/ai/ask`, s, json('POST', { question, period, history })),
  // ---- eeljit hicheeliin tuluvluguu ----
  lessonCatalog: (s: Session) => call<LessonCatalog>(`${cls(s)}/lesson-plans/catalog?subject=math`, s),
  lessonGenerate: (s: Session, g: { lesson_id: string; minutes: 40 | 80; methods: string[]; note: string }) =>
    call<{ plan: LessonPlan; warnings: string[]; sources: TextbookSource[] }>(`${cls(s)}/lesson-plans/generate`, s, json('POST', { subject: 'math', ...g })),
  // AI-gvi zagvar: internetgvi, key-gvi ved ch ajillana
  lessonTemplate: (s: Session, g: { lesson_id: string; minutes: 40 | 80; methods: string[]; note: string }) =>
    call<{ plan: LessonPlan; warnings: string[]; sources: TextbookSource[] }>(`${cls(s)}/lesson-plans/template`, s, json('POST', { subject: 'math', ...g })),
  lessonMethods: (s: Session, lessonId: string) =>
    call<{ suggested: string[]; all: string[] }>(`${cls(s)}/lesson-plans/methods?lesson_id=${enc(lessonId)}`, s),
  lessonDocxBatch: (s: Session, body: { lesson_ids: string[]; approver: string; teacher: string; class_name: string }) =>
    downloadDocx(`${cls(s)}/lesson-plans/docx-batch`, s, body),
  lessonSavedList: (s: Session) => call<{ lesson_id: string; code: string | null; topic: string; updated_at: number }[]>(`${cls(s)}/lesson-plans/saved`, s),
  lessonSaved: (s: Session, lessonId: string) => call<{ plan: LessonPlan; updated_at: number }>(`${cls(s)}/lesson-plans/saved/${enc(lessonId)}`, s),
  lessonSave: (s: Session, lessonId: string, plan: LessonPlan) =>
    call<{ ok: boolean; updated_at: number }>(`${cls(s)}/lesson-plans/saved/${enc(lessonId)}`, s, json('PUT', { plan })),
  lessonDelete: (s: Session, lessonId: string) => call<{ ok: boolean }>(`${cls(s)}/lesson-plans/saved/${enc(lessonId)}`, s, json('DELETE')),
  lessonDocx: (s: Session, body: { plan: LessonPlan; approver: string; teacher: string; class_name: string }) => downloadDocx(`${cls(s)}/lesson-plans/docx`, s, body),
  // ---- burtgel ----
  login: (username: string, password: string) =>
    call<{ token: string; expires_at: number; user: User }>('/auth/login', undefined, json('POST', { username, password })),
  me: (token: string) => call<{ user: User; classes: ClassInfo[] }>('/auth/me', { token }),
  logout: (token: string) => call<{ ok: boolean }>('/auth/logout', { token }, json('POST')),
  changePassword: (token: string, old_password: string, new_password: string) =>
    call<{ ok: boolean }>('/auth/password', { token }, json('POST', { old_password, new_password })),
  // ---- elselt (bagsh) ----
  enrollment: (s: Session) => call<{ join_approval: boolean; students: EnrollmentStudent[] }>(`${cls(s)}/enrollment`, s),
  decide: (s: Session, student: string, status: Exclude<EnrollmentStatus, 'pending'>) =>
    call<EnrollmentStudent>(`${cls(s)}/enrollment/${enc(student)}`, s, json('POST', { status })),
  addStudent: (s: Session, nickname: string) => call<EnrollmentStudent>(`${cls(s)}/students`, s, json('POST', { nickname })),
  setJoinApproval: (s: Session, v: boolean) => call<{ join_approval: boolean }>(`${cls(s)}/join-approval`, s, json('PUT', { join_approval: v })),
  // ---- admin ----
  adminTeachers: (token: string) => call<AdminTeacher[]>('/admin/teachers', { token }),
  adminCreateTeacher: (token: string, username: string, display_name: string, role: 'teacher' | 'admin') =>
    call<AdminTeacher>('/admin/teachers', { token }, json('POST', { username, display_name, role })),
  adminPatchTeacher: (token: string, id: string, p: { display_name?: string; active?: boolean; reset_password?: boolean }) =>
    call<AdminTeacher>(`/admin/teachers/${enc(id)}`, { token }, json('PATCH', p)),
  adminClasses: (token: string) => call<AdminClass[]>('/admin/classes', { token }),
  adminCreateClass: (token: string, name: string, grade: number, teacher_ids: string[]) =>
    call<AdminClass>('/admin/classes', { token }, json('POST', { name, grade, teacher_ids })),
  adminClassTeachers: (token: string, code: string, teacher_ids: string[]) =>
    call<AdminClass>(`/admin/classes/${enc(code)}/teachers`, { token }, json('PUT', { teacher_ids })),
  adminStudents: (token: string, p: { class_code?: string; status?: string; q?: string }) => {
    const qs = new URLSearchParams(Object.entries(p).filter(([, v]) => v) as [string, string][]).toString()
    return call<EnrollmentStudent[]>(`/admin/students${qs ? `?${qs}` : ''}`, { token })
  },
  adminStudentStatus: (token: string, code: string, status: Exclude<EnrollmentStatus, 'pending'>) =>
    call<EnrollmentStudent>(`/admin/students/${enc(code)}/status`, { token }, json('POST', { status })),
  adminTransfer: (token: string, code: string, class_code: string) =>
    call<EnrollmentStudent>(`/admin/students/${enc(code)}/transfer`, { token }, json('POST', { class_code })),
}
