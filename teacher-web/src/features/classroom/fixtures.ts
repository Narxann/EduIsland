// TEST FIXTURE: zuvhun hugjuulelt (npm run dev) ba browser test-d. Production build-d ashiglagdahgui
// (isFixtureEnabled() import.meta.env.DEV shalgana). Backend, ugugdliin sand yamar ch suragch nemehgui.
import type { ClassroomResponse, ClassroomStudent, StudentDetail } from '../../api/types'

// togtvortoi pseudo-random (test davtagdahad ijil ur dun)
function rng(seed: number) {
  let s = seed >>> 0
  return () => {
    s = (s * 1664525 + 1013904223) >>> 0
    return s / 2 ** 32
  }
}

const NAMES = ['Тэмүүлэн', 'Анужин', 'Билгүүн', 'Номин', 'Тэлмүүн', 'Мишээл', 'Хулан', 'Энхжин', 'Дөлгөөн', 'Сондор',
  'Ариунаа', 'Төгөлдөр', 'Марал', 'Од', 'Эрдэнэ', 'Саруул', 'Батзориг', 'Нандин', 'Гэрэл', 'Хүслэн']

export function makeFixtureClassroom(n: number, now = Date.now() / 1000): ClassroomResponse {
  const r = rng(n * 7919 + 13)
  const students: ClassroomStudent[] = Array.from({ length: n }, (_, i) => {
    const status = r() < 0.55 ? 'online' : r() < 0.85 ? 'offline' : 'unknown'
    const k = Math.round(r() * 420)
    return {
      student_code: `TEST-${String(i + 1).padStart(3, '0')}`,
      nickname: `${NAMES[i % NAMES.length]}${i >= NAMES.length ? ` ${Math.floor(i / NAMES.length) + 1}` : ''}`,
      avatar: { skin: i % 4, hair: i % 4, hair_col: i % 5, shirt: '#2f6fde', wear: {} },
      order: i + 1,
      joined_at: now - (n - i) * 3600,
      presence: {
        status,
        last_heartbeat: status === 'unknown' ? null : now - (status === 'online' ? r() * 40 : 600 + r() * 5000),
        session_started_at: status === 'online' ? now - 1200 : null,
      },
      today_active_sec: Math.round(r() * 3600),
      knowledge_score: k,
      attempts: Math.round(k / 7),
      progress: { rooms_practiced: Math.min(11, Math.round(k / 40)), rooms_total: 11 },
      open_help_requests: r() < 0.1 ? 1 : 0,
      last_event_ts: now - r() * 7200,
    }
  })
  const online = students.filter((s) => s.presence.status === 'online').length
  return {
    class: { class_code: 'TEST-FIXTURE', grade: 8, name: `Тест (${n})` },
    server_time: now,
    presence_supported: true,
    online_window_sec: 90,
    students,
    board: {
      today_assignment: { available: false, reason: 'assignments_not_implemented' },
      assignment_completion: { available: false, reason: 'assignments_not_implemented' },
      class_avg_knowledge: n ? Math.round((students.reduce((a, s) => a + s.knowledge_score, 0) / n) * 10) / 10 : null,
      active_students: online,
      student_count: n,
    },
    last_event_ts: now - 120,
  }
}

export function makeFixtureStudent(s: ClassroomStudent, now = Date.now() / 1000): StudentDetail {
  const r = rng(s.order * 31 + 7)
  const days = 10
  let total = 0
  const series = Array.from({ length: days }, (_, i) => {
    const gained = Math.round((s.knowledge_score / days) * (0.5 + r()))
    total += gained
    const d = new Date((now - (days - 1 - i) * 86400) * 1000)
    return { date: d.toISOString().slice(0, 10), gained, total }
  })
  return {
    student_code: s.student_code,
    nickname: s.nickname,
    avatar: s.avatar,
    joined_at: s.joined_at,
    presence: s.presence,
    overview: {
      knowledge_score: s.knowledge_score,
      attempts: s.attempts,
      first_try_acc: s.attempts ? 0.4 + r() * 0.5 : null,
      today_active_sec: s.today_active_sec,
      total_active_sec: s.today_active_sec * 6,
      first_activity_ts: now - 10 * 86400,
      last_activity_ts: s.last_event_ts,
      help_requests_today: s.open_help_requests,
      help_requests_total: s.open_help_requests + 2,
      last_location: { subject: 'physics', chapter: 1, room: 2 },
    },
    knowledge_series: series,
    subjects: [
      { subject: 'physics', name: 'Физик', rooms_total: 8, rooms_practiced: 3, knowledge: Math.round(s.knowledge_score * 0.7), attempts: 20,
        chapters: [{ chapter: 1, name: 'Хөдөлгөөн', rooms: [1, 2, 3].map((room) => ({ room, practiced: room < 3, attempts: 6, first_try_acc: 0.5, hints: 1, sec: 400, last_ts: now - 3600, knowledge: 40 })) }] },
      { subject: 'math', name: 'Математик', rooms_total: 3, rooms_practiced: 1, knowledge: Math.round(s.knowledge_score * 0.3), attempts: 8,
        chapters: [{ chapter: 1, name: 'Тэгшитгэл', rooms: [{ room: 1, practiced: true, attempts: 8, first_try_acc: 0.62, hints: 0, sec: 300, last_ts: now - 7200, knowledge: 60 }] }] },
    ],
    weak_skills: [
      { skill_id: '2.1', subject: 'physics', n: 6, first_try: 2, first_try_acc: 0.333, hints: 3, extra_attempts: 7,
        items: [{ qid: 'phys-2.1-004', ts: now - 5000, attempts: 3, hints_used: 1, sec: 95, chapter: 1, room: 1 }] },
    ],
    wrong_answer_detail_available: false,
    activity: Array.from({ length: 12 }, (_, i) => ({
      type: i % 5 === 4 ? 'teacher_help_requested' as const : 'exercise_completed' as const,
      ts: now - i * 900, subject: 'physics', chapter: 1, room: 1 + (i % 3), attempts: 1 + (i % 3), hints_used: i % 4 === 0 ? 1 : 0, qid: `q${i}`,
    })),
  }
}
