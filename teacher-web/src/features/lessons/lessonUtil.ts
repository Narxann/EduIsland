// Eeljit hicheeliin huudasnii jijig tuslah functionuud
import type { LessonTaskLevel } from '../../api/types'

export const LEVELS: { key: LessonTaskLevel; label: string; hint: string }[] = [
  { key: 'knowledge', label: 'Мэдлэг ойлголт', hint: 'Тодорхойлолт, томьёо, энгийн хэрэглээ' },
  { key: 'application', label: 'Хэрэглээ, асуудал шийдвэрлэх', hint: 'Ахуй амьдралын бодлого' },
  { key: 'thinking', label: 'Сэтгэн бодох', hint: 'Үндэслэх, харьцуулах, олон аргаар' },
]

export type Mode = 'template' | 'ai'

export function clock(ts: number) {
  const d = new Date(ts * 1000)
  return `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`
}

/** Hicheeliin jil 9-r sariin 1-nd ehelne gej vzeed odoogiin 7 hongiig oiroltsoogoor tootsno.
 *  Amraltyn 7 honog orvol 1-2-oor zorj bolno, tiim uchraas zuvhun "ene 7 hongiin" temdeg bolgon ashiglana. */
export function schoolWeek(now = new Date()): number {
  const y = now.getMonth() >= 8 ? now.getFullYear() : now.getFullYear() - 1
  const start = new Date(y, 8, 1)
  return Math.floor((now.getTime() - start.getTime()) / (7 * 24 * 3600 * 1000)) + 1
}

export function saveBlob(blob: Blob, filename: string) {
  const url = URL.createObjectURL(blob)
  const a = document.createElement('a')
  a.href = url
  a.download = filename
  a.click()
  URL.revokeObjectURL(url)
}

/** "Хосоор ажиллах, Миний арга" <-> ["Хосоор ажиллах", "Миний арга"] */
export const splitMethods = (s: string) => s.split(/\s*[,;]\s*/).map((x) => x.trim()).filter(Boolean)

// batlah menejer, bagshiin ner: nuuts bish tul ene browser-t sanana
const PREFS = 'eduisland.lessonplan.prefs'
export interface LessonPrefs { approver: string; teacher: string; methods: string[]; minutes: 40 | 80 }
export function loadPrefs(teacher: string): LessonPrefs {
  try {
    const v = JSON.parse(localStorage.getItem(PREFS) ?? '{}') as Partial<LessonPrefs>
    return {
      approver: typeof v.approver === 'string' ? v.approver : '',
      teacher: typeof v.teacher === 'string' && v.teacher ? v.teacher : teacher,
      methods: Array.isArray(v.methods) ? v.methods.filter((x): x is string => typeof x === 'string').slice(0, 8) : [],
      minutes: v.minutes === 80 ? 80 : 40,
    }
  } catch {
    return { approver: '', teacher, methods: [], minutes: 40 }
  }
}
export function savePrefs(p: LessonPrefs) {
  try {
    localStorage.setItem(PREFS, JSON.stringify(p))
  } catch {
    // haagdsan bol zugeer
  }
}
