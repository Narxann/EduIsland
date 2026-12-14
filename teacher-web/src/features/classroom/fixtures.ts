// TEST FIXTURE: zuvhun hugjuulelt (npm run dev) ba browser test-d. Production build-d ashiglagdahgui
// (isFixtureEnabled() import.meta.env.DEV shalgana). Backend, ugugdliin sand yamar ch suragch nemehgui.
import type { ClassroomResponse, ClassroomStudent, Period, StudentDetail } from '../../api/types'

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

const Q = (text: string, correct: string | null, opts: string[] = []) => ({ kind: 'question' as const, text, options: opts, correct_answer: correct, explanation: null })

export function makeFixtureStudent(s: ClassroomStudent, period: Period = 'all', now = Date.now() / 1000): StudentDetail {
  const r = rng(s.order * 31 + 7)
  const day0 = now - ((now + 8 * 3600) % 86400)
  const nb = period === 'day' ? 24 : period === 'week' ? 7 : period === 'month' ? 30 : 45
  const step = period === 'day' ? 3600 : 86400
  const start = period === 'day' ? day0 : day0 - (nb - 1) * 86400
  let total = Math.round(s.knowledge_score * (period === 'all' ? 0 : period === 'month' ? 0.3 : period === 'week' ? 0.7 : 0.92))
  const base = total
  const series = Array.from({ length: nb }, (_, i) => {
    const gained = r() < 0.45 ? 0 : Math.round(((s.knowledge_score - base) / nb) * (0.4 + r() * 1.4))
    total += gained
    const d = new Date((start + i * step) * 1000)
    const label = step === 3600 ? `${String(d.getHours()).padStart(2, '0')}:00` : `${String(d.getMonth() + 1).padStart(2, '0')}.${String(d.getDate()).padStart(2, '0')}`
    return { label, start_ts: start + i * step, gained, total }
  })
  const att = (i: number, q: ReturnType<typeof Q> | null, attempts: number, hints: number) => ({
    qid: `q${i}`, ts: now - i * 2400, attempts, hints_used: hints, sec: 40 + i * 5, subject: 'physics', chapter: 1, room: 2, first_try: attempts === 1 && hints === 0, question: q,
  })
  const weakItems = [
    att(1, Q('Машин 2 цагт 120 км явсан. Дундаж хурд хэд вэ?', '60 км/ц', ['40 км/ц', '60 км/ц', '120 км/ц', '240 км/ц']), 3, 1),
    att(2, Q('Бөмбөгний дундаж хурд хэд вэ? (v = s / t)', '1.5 м/с', ['1.5 м/с', '2.16 м/с', '0.67 м/с']), 2, 0),
    att(3, null, 1, 0),
  ]
  const room = (room: number, title: string, done: boolean, practiced: boolean) => ({
    room, title, topic: 'Физик VIII (2019), 2.1. Жигд хөдөлгөөн', practiced, completed: done, completion_known: true,
    ...(practiced ? { attempts: 6, first_try_acc: 0.5, hints: 1, sec: 400, last_ts: now - 3600, knowledge: 40 } : {}),
  })
  return {
    student_code: s.student_code,
    nickname: s.nickname,
    avatar: s.avatar,
    joined_at: s.joined_at,
    presence: s.presence,
    overview: {
      knowledge_score: s.knowledge_score, attempts: s.attempts, first_try_acc: s.attempts ? 0.4 + r() * 0.5 : null,
      today_active_sec: s.today_active_sec, today_attempts: 6, today_knowledge: 42, total_active_sec: s.today_active_sec * 6, active_days: 9,
      first_activity_ts: now - 30 * 86400, last_activity_ts: s.last_event_ts, help_requests_today: s.open_help_requests,
      help_requests_total: s.open_help_requests + 2, rooms_completed: 2, last_location: { subject: 'physics', chapter: 1, room: 2, room_title: 'Хурдны бодлого' },
    },
    period: { name: period, start_ts: start },
    period_summary: { knowledge_gained: total - base, attempts: 12, first_try_acc: 0.58, active_sec: 3400, help_requests: 1 },
    knowledge_series: series,
    subjects: [
      { subject: 'physics', name: 'Физик', rooms_total: 8, rooms_practiced: 2, rooms_completed: 1, knowledge: Math.round(s.knowledge_score * 0.7), attempts: 20,
        knowledge_in_period: Math.round((total - base) * 0.7), attempts_in_period: 9, first_try_acc: 0.55, recent: weakItems,
        chapters: [{ chapter: 1, name: 'Хөдөлгөөн', rooms: [room(1, 'Бөмбөгний хурд', true, true), room(2, 'Хурдны бодлого', false, true), room(3, 'Налуу хавтгай', false, false)] }] },
      { subject: 'math', name: 'Математик', rooms_total: 3, rooms_practiced: 1, rooms_completed: 1, knowledge: Math.round(s.knowledge_score * 0.3), attempts: 8,
        knowledge_in_period: Math.round((total - base) * 0.3), attempts_in_period: 3, first_try_acc: 0.62, recent: [],
        chapters: [{ chapter: 1, name: 'Тэгшитгэл', rooms: [room(1, 'Жингийн тэнцвэр', true, true)] }] },
    ],
    skills: [
      { skill_id: 'Физик VIII (2019), 2.1. Жигд хөдөлгөөн, х.46-59', subject: 'physics', n: 6, first_try: 2, first_try_acc: 0.333, hints: 3, extra_attempts: 7 },
      { skill_id: 'Математик VIII, 1.2. Тэгшитгэл', subject: 'math', n: 8, first_try: 6, first_try_acc: 0.75, hints: 0, extra_attempts: 2 },
    ],
    weak_skills: [
      { skill_id: 'Физик VIII (2019), 2.1. Жигд хөдөлгөөн, х.46-59', subject: 'physics', n: 6, first_try: 2, first_try_acc: 0.333, hints: 3, extra_attempts: 7, items: weakItems },
    ],
    wrong_answer_detail_available: false,
    activity: Array.from({ length: 14 }, (_, i) => ({
      type: (['room_completed', 'exercise_completed', 'exercise_completed', 'teacher_help_requested', 'room_started'] as const)[i % 5]!,
      ts: now - i * 900, subject: 'physics', chapter: 1, room: 1 + (i % 3), room_title: 'Бөмбөгний хурд', attempts: 1 + (i % 3), hints_used: i % 4 === 0 ? 1 : 0,
      qid: `q${i}`, question: i % 2 ? 'Бөмбөгний дундаж хурд хэд вэ? (v = s / t)' : null,
    })),
  }
}
