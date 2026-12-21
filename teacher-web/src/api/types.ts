// Backend (FastAPI) /teacher/classes/{code}/classroom ba /students/{code}-iin butets.
// Game Points (coin) ene turluudad zoriudaar baihgui: medlegiin onootoi holihgui.

export interface Avatar {
  skin?: number
  hair?: number
  hair_col?: number
  shirt?: string
  wear?: Record<string, string>
}

export type PresenceStatus = 'online' | 'offline' | 'unknown'

export interface Presence {
  status: PresenceStatus
  last_heartbeat: number | null
  session_started_at: number | null
}

export interface ClassroomStudent {
  student_code: string
  nickname: string
  avatar: Avatar | null
  order: number
  joined_at: number | null
  presence: Presence
  today_active_sec: number
  knowledge_score: number
  attempts: number
  progress: { rooms_practiced: number; rooms_total: number | null }
  open_help_requests: number
  last_event_ts: number | null
}

export interface Unavailable {
  available: false
  reason: string
}

export interface ClassroomResponse {
  class: { class_code: string; grade: number; name: string }
  server_time: number
  presence_supported: boolean
  online_window_sec: number
  students: ClassroomStudent[]
  board: {
    today_assignment: Unavailable | { available: true; count: number; title: string | null; deadline: number | null }
    assignment_completion: Unavailable | { available: true; value: number | null; done: number; total: number }
    class_avg_knowledge: number | null
    active_students: number | null
    student_count: number
  }
  last_event_ts: number | null
}

export type Period = 'day' | 'week' | 'month' | 'all'

export interface QuestionInfo {
  kind: 'question' | 'lab_step'
  text: string
  options: string[]
  correct_answer: string | null
  explanation: string | null
}

export interface AttemptView {
  qid: string | null
  ts: number
  attempts: number
  hints_used: number
  sec: number | null
  subject: string | null
  chapter: number | null
  room: number | null
  first_try: boolean
  question: QuestionInfo | null
}

export interface RoomStat {
  room: number
  title: string | null
  topic: string | null
  practiced: boolean
  completed: boolean
  completion_known: boolean
  attempts?: number
  first_try_acc?: number
  hints?: number
  sec?: number
  last_ts?: number
  knowledge?: number
}

export interface SubjectStat {
  subject: string
  name: string
  rooms_total: number
  rooms_practiced: number
  rooms_completed: number
  knowledge: number
  attempts: number
  knowledge_in_period: number
  attempts_in_period: number
  first_try_acc: number | null
  recent: AttemptView[]
  chapters: { chapter: number; name: string; rooms: RoomStat[] }[]
}

export interface SkillSummary {
  skill_id: string
  subject: string | null
  n: number
  first_try: number
  first_try_acc: number
  hints: number
  extra_attempts: number
}

export interface WeakSkill extends SkillSummary {
  items: AttemptView[]
}

export type ActivityType = 'exercise_completed' | 'teacher_help_requested' | 'room_started' | 'room_completed'

export interface ActivityItem {
  type: ActivityType
  ts: number
  subject: string | null
  chapter: number | null
  room: number | null
  room_title?: string | null
  attempts?: number | null
  hints_used?: number | null
  qid?: string | null
  question?: string | null
}

export interface StudentDetail {
  student_code: string
  nickname: string
  avatar: Avatar | null
  joined_at: number | null
  presence: Presence
  overview: {
    knowledge_score: number
    attempts: number
    first_try_acc: number | null
    today_active_sec: number
    today_attempts: number
    today_knowledge: number
    total_active_sec: number
    active_days: number
    first_activity_ts: number | null
    last_activity_ts: number | null
    help_requests_today: number
    help_requests_total: number
    rooms_completed: number
    last_location: { subject: string | null; chapter: number | null; room: number | null; room_title: string | null } | null
  }
  period: { name: Period; start_ts: number }
  period_summary: { knowledge_gained: number; attempts: number; first_try_acc: number | null; active_sec: number; help_requests: number }
  knowledge_series: { label: string; start_ts: number; gained: number; total: number }[]
  subjects: SubjectStat[]
  skills: SkillSummary[]
  weak_skills: WeakSkill[]
  wrong_answer_detail_available: boolean
  activity: ActivityItem[]
}

// ---------- Daalgavar (Phase 3) ----------
export type AssignmentKind = 'game_level' | 'custom'
export type TargetKind = 'class' | 'students' | 'group'
export type AssignmentStatus = 'draft' | 'published' | 'archived'

export interface AssignmentQuestion {
  text: string
  answer: string
  score: number
  options: string[]
}

export interface AssignmentInput {
  kind: AssignmentKind
  title: string
  instructions: string
  subject: string | null
  chapter: number | null
  room: number | null
  questions: AssignmentQuestion[]
  deadline: number | null
  target_kind: TargetKind
  target_ids: string[]
  source: 'teacher' | 'ai'
}

export interface Assignment extends AssignmentInput {
  assignment_id: string
  class_code: string
  total_score: number
  status: AssignmentStatus
  created_at: number
  published_at: number | null
  target_count: number
  done_count: number
  completion: number | null
  overdue: boolean
}

export interface SubmissionAnswer {
  answer: string
  auto_correct: boolean
  score: number
  needs_review: boolean
  teacher_score: number | null
}

export interface Submission {
  submission_id: string
  answers: SubmissionAnswer[]
  total_score: number
  status: 'submitted' | 'graded'
  submitted_at: number
  reviewed_at: number | null
}

export type StudentAssignmentStatus = 'not_started' | 'in_progress' | 'practiced' | 'completed' | 'not_submitted' | 'needs_review' | 'graded'

export interface AssignmentDetail extends Assignment {
  per_student: {
    student_code: string
    nickname: string
    status: StudentAssignmentStatus
    completed_at: number | null
    attempts?: number
    score?: number | null
    submission: Submission | null
  }[]
}

export interface Group {
  group_id: string
  name: string
  members: string[]
}

export interface CurriculumSubject {
  subject: string
  name: string
  chapters: { chapter: number; name: string; rooms: { room: number; title: string; topic: string | null; completion_detectable: boolean }[] }[]
}

export interface GenerateInput {
  subject: 'physics' | 'math'
  topic: string
  difficulty: 'easy' | 'medium' | 'hard'
  count: number
  question_type: 'short_answer' | 'multiple_choice'
  use_rag?: boolean
}

/** RAG: AI daalgavar uusgehed ashiglasan suragh bichgiin huudas */
export interface TextbookSource {
  book: string
  page: number | null
  chapter: string
}

// ---------- Dashboard (Phase 4) ----------
export interface PeriodAgg {
  attempts: number
  knowledge: number
  first_try_acc: number | null
  active_sec: number
  active_students: number
}

export interface Grading {
  enabled: boolean
  weight: number
  target: number
  approved_at: number | null
  max_weight: number
}

export type RiskCode = 'low_predicted_success' | 'inactive' | 'help_requested_today'

export interface Dashboard {
  class: { class_code: string; grade: number; name: string }
  period: { name: Period; start_ts: number }
  student_count: number
  overview: PeriodAgg & { help_requests: number; students_never_active: number }
  previous: PeriodAgg
  activity_series: { label: string; start_ts: number; attempts: number; active_students: number; knowledge: number }[]
  subjects: { subject: string; name: string; attempts: number; first_try_acc: number | null; knowledge: number; avg_room_coverage: number | null; rooms_total: number }[]
  weak_topics: { skill_id: string; subject: string | null; attempts: number; first_try_acc: number; hints: number; students: number; struggling_students: number }[]
  at_risk: { student_code: string; nickname: string; attempts: number; reasons: { code: RiskCode; value: number }[] }[]
  at_risk_model: string
  assignments: { today_assignment: { available: true; count: number; title: string | null; deadline: number | null }; assignment_completion: { available: true; value: number | null; done: number; total: number } }
  grading: Grading & { rows: { student_code: string; nickname: string; knowledge: number; points: number }[] | null }
}

// ---------- AI tuslah (Phase 5) ----------
export interface AiReportContent {
  summary: string
  strengths: string[]
  weaknesses: string[]
  trends: string
  strategies: string[]
}

export interface AiReport {
  report_id: string
  kind: 'weekly' | 'manual'
  period: Period
  created_at: number
  content: AiReportContent
  stats?: Pick<Dashboard, 'overview' | 'previous' | 'activity_series' | 'subjects' | 'weak_topics' | 'student_count'>
}

// ---------- Burtgel, admin, elselt (Phase 6) ----------
export type Role = 'teacher' | 'admin'

export interface User {
  teacher_id: string
  username: string
  display_name: string
  role: Role
  active: boolean
  must_change_password: boolean
}

export interface ClassInfo {
  class_code: string
  name: string
  grade: number
}

export type EnrollmentStatus = 'pending' | 'active' | 'rejected' | 'removed'

export interface EnrollmentStudent {
  student_code: string
  nickname: string
  class_code: string
  status: EnrollmentStatus
  manual: boolean
  created_at: number | null
  requested_at: number | null
  decided_at: number | null
  class_name?: string
}

export interface AdminTeacher extends User {
  classes: string[]
  created_at: number
  temporary_password?: string
}

export interface AdminClass extends ClassInfo {
  teacher_ids: string[]
  counts: Record<EnrollmentStatus, number>
  join_approval: boolean
}

// ---- eeljit hicheeliin tuluvluguu ----
export interface LessonItem {
  id: string
  no: number
  code: string | null
  objective: string
  textbook_pages: number[]
  week: number | null
}

export interface LessonUnit {
  id: string
  name: string
  area: string
  term: string
  hours: number
  lessons: LessonItem[]
}

export interface LessonCatalog {
  subject: string
  grade: number
  source: { year_plan: string; guide: string; textbook: string }
  units: LessonUnit[]
}

export type LessonTaskLevel = 'knowledge' | 'application' | 'thinking'

export interface LessonTask {
  text: string
  answer: string
  source: string
}

export interface LessonStage {
  name: string
  minutes: number
  teacher: string
  student: string
  notes: string
}

export interface LessonPlan {
  subject: string
  grade: number
  unit: string
  lesson_no: number
  code: string
  objective: string
  topic: string
  minutes: number
  goal: string
  method: string
  materials: string
  stages: LessonStage[]
  tasks: Partial<Record<LessonTaskLevel, LessonTask[]>>
  independent: string
  homework: string
  criteria: string[]
  sources: { book: string; page: number }[]
}
