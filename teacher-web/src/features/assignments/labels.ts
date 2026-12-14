import type { Assignment, AssignmentKind, ClassroomStudent, Group, StudentAssignmentStatus } from '../../api/types'

export const KIND_LABEL: Record<AssignmentKind, string> = { game_level: 'Тоглоомын түвшин', custom: 'Өөрийн даалгавар' }

export const STATUS_LABEL: Record<StudentAssignmentStatus, string> = {
  not_started: 'Эхлээгүй',
  in_progress: 'Хийж байгаа',
  practiced: 'Хийсэн',
  completed: 'Дуусгасан',
  not_submitted: 'Илгээгээгүй',
  needs_review: 'Шалгах шаардлагатай',
  graded: 'Дүгнэгдсэн',
}

export const STATUS_TONE: Record<StudentAssignmentStatus, string> = {
  not_started: '',
  in_progress: 'tag--warn',
  practiced: 'tag--ok',
  completed: 'tag--ok',
  not_submitted: '',
  needs_review: 'tag--warn',
  graded: 'tag--ok',
}

export function targetText(a: Pick<Assignment, 'target_kind' | 'target_ids'>, students: ClassroomStudent[], groups: Group[]): string {
  if (a.target_kind === 'class') return 'Бүх анги'
  if (a.target_kind === 'group') {
    const names = a.target_ids.map((id) => groups.find((g) => g.group_id === id)?.name ?? id)
    return `Бүлэг: ${names.join(', ')}`
  }
  const names = a.target_ids.map((id) => students.find((s) => s.student_code === id)?.nickname || id)
  return names.length <= 3 ? names.join(', ') : `${names.slice(0, 3).join(', ')} +${names.length - 3}`
}
