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
    today_assignment: Unavailable
    assignment_completion: Unavailable
    class_avg_knowledge: number | null
    active_students: number | null
    student_count: number
  }
  last_event_ts: number | null
}

export interface RoomStat {
  room: number
  practiced: boolean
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
  knowledge: number
  attempts: number
  chapters: { chapter: number; name: string; rooms: RoomStat[] }[]
}

export interface WeakSkill {
  skill_id: string
  subject: string | null
  n: number
  first_try: number
  first_try_acc: number
  hints: number
  extra_attempts: number
  items: { qid: string | null; ts: number; attempts: number; hints_used: number; sec: number | null; chapter: number | null; room: number | null }[]
}

export type ActivityType = 'exercise_completed' | 'teacher_help_requested'

export interface ActivityItem {
  type: ActivityType
  ts: number
  subject: string | null
  chapter: number | null
  room: number | null
  attempts?: number | null
  hints_used?: number | null
  qid?: string | null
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
    total_active_sec: number
    first_activity_ts: number | null
    last_activity_ts: number | null
    help_requests_today: number
    help_requests_total: number
    last_location: { subject: string | null; chapter: number | null; room: number | null } | null
  }
  knowledge_series: { date: string; gained: number; total: number }[]
  subjects: SubjectStat[]
  weak_skills: WeakSkill[]
  wrong_answer_detail_available: boolean
  activity: ActivityItem[]
}
